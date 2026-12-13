;; Validate each block from physical field relationships. In the
;; six-action projection the receiver sees three 1FA/2FA insertions,
;; each with a fresh nonce. Only one protected operation uses this sid.
(in-package "ACL2")
(include-book "source")

(defun uf-nonce (row) (h-get :nonce (h-get :req row)))
(defun uf-inputs (first final row)
  (let ((a (uf-nonce first)) (b (uf-nonce final)) (c (uf-nonce row)))
    (and a b c (not (equal a b)) (not (equal a c)) (not (equal b c))
         (stringp (ul-sid row)) (not (equal (ul-sid row) "")))))

(defun uf-fields (first final send row)
  (and (uf-inputs first final row) (uf-challenge first)
       (equal (rx-run final) (uf-args first))
       (eq (uf-terminal final) :consumed)
       (ul-session final) (equal (h-get :task (ul-session final)) "sign")
       (equal (ul-id final) (ul-sid row))
       (equal (ul-sid send) (ul-sid row))
       (natp (ul-end final)) (< 4 (ul-end final))))

(defun uf-cycle (first final send row)
  (cons (cons :sign row) (uf-front first final send)))

(local
 (defthm uf-zero
   (equal (r-n row nil) (list 0 (h-get :nonce (h-get :req row))))
   :hints (("Goal" :in-theory (enable h-get h-map r-n)))))

(local (in-theory
        (e/d (uf-check uf-chunk uf-sequence uf-fields uf-inputs uf-nonce uf-cycle
              uf-terminal uf-args uf-challenge ul-id ul-sid ul-session ul-end rx-run
              r-fido-start r-fido-finish r-task-view r-touch r-request
              fi-slot fi-log fi-state fi-op fi-cache fi-cache-event fi-created fi-authenticated
              fi-ch fi-run fi-deadline
              r-local-checks r-schedule sp-shape r-fido-window r-common-window
              r-issue r-ceremony r-eligible r-fresh r-iv-unique r-receipt
              sp-unused-iv sp-record sp-insertion sp-hits sp-current sp-rid
              sp-honest sp-client ul-packet)
             (r-label r-n r-iv sp-box r-envelope h-pending h-provider
              fi-outer fi-assertion fi-uv fi-ka fi-token))))

(defthm uf-scheduled
  (let* ((front (uf-front first final send)) (entries (uf-cycle first final send row))
         (tr (uf-sequence entries)))
    (implies (and (uf-fields first final send row)
                  (ul-packet row nil (uf-sequence front)))
             (and (uf-check entries) (equal (len tr) 6)
                  (eq (fi-state (uf-challenge first) (fi-log tr)) :consumed)
                  (equal (fi-consumed-count (uf-challenge first) (fi-log tr)) 1)
                  (not (sp-live :c1 (ul-sid row) tr)))))
  :hints (("Goal" :in-theory (enable sp-live fi-consumed-count pf-sel-step)))
  :rule-classes nil)
