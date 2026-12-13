;; G3f symbolic ordering only (GOALS bb150a6, Erasure and G3f).
;; Newest event first. B is one opaque matched binding, including the
;; endpoints, session and transcript. A :later event marks an exposure
;; point, without modelling its contents. Effective local erasure is
;; an external A6a/A6b assumption. The order does not measure elapsed time.

(in-package "ACL2")

(defun cp-local-final (role b e)
  (case role
    (:client (or (equal e (list :client-final b :processed))
                 (equal e (list :client-final b :abandoned))
                 (equal e (list :client-final b :timeout))))
    (:server (or (equal e (list :server-final b :constructed))
                 (equal e (list :server-final b :abandoned))))
    (otherwise nil)))

(defun cp-local-erase (role b e)
  (case role
    (:client (equal e (list :erase-client b)))
    (:server (equal e (list :erase-server b)))
    (otherwise nil)))

(defun cp-seen (event tr)
  (and (consp tr)
       (or (equal event (car tr)) (cp-seen event (cdr tr)))))

(defun cp-finalized (role b tr)
  (and (consp tr)
       (or (cp-local-final role b (car tr))
           (cp-finalized role b (cdr tr)))))

(defun cp-erased (role b tr)
  (and (consp tr)
       (or (cp-local-erase role b (car tr))
           (cp-erased role b (cdr tr)))))

(defun cp-both-erased (b tr)
  (and (cp-erased :client b tr) (cp-erased :server b tr)))

;; The two endpoint orders refer to the same completion but are
;; otherwise independent. Final dispositions and erasures are one-shot.
(defun cp-local-step (role b e tr)
  (and (implies (cp-local-final role b e)
                (and (cp-seen (list :complete b) tr)
                     (not (cp-finalized role b tr))))
       (implies (cp-local-erase role b e)
                (and (cp-finalized role b tr)
                     (not (cp-erased role b tr))))))

;; Reserved events for this binding have exact shapes. Other bindings
;; and unrelated event types stutter. A later observation may recur.
(defun cp-event-shape (b e)
  (if (and (consp e) (consp (cdr e)) (equal (cadr e) b))
      (case (car e)
        (:client-final (cp-local-final :client b e))
        (:server-final (cp-local-final :server b e))
        ((:match :complete :erase-client :erase-server :later)
         (equal (cddr e) nil))
        (otherwise t))
    t))

(defun cp-step (b e tr)
  (and (cp-event-shape b e)
       (implies (equal e (list :match b))
                (not (cp-seen (list :match b) tr)))
       (implies (equal e (list :complete b))
                (and (cp-seen (list :match b) tr)
                     (not (cp-seen (list :complete b) tr))))
       (cp-local-step :client b e tr)
       (cp-local-step :server b e tr)
       (implies (equal e (list :later b)) (cp-both-erased b tr))))

(defun cp-order (b tr)
  (if (consp tr)
      (and (cp-order b (cdr tr)) (cp-step b (car tr) (cdr tr)))
    (equal tr nil)))

(defthm cp-match-and-completion-once
  (implies (cp-order b (cons e tr))
           (and (implies (equal e (list :match b))
                         (not (cp-seen (list :match b) tr)))
                (implies (equal e (list :complete b))
                         (not (cp-seen (list :complete b) tr)))))
  :rule-classes nil)

(defthm cp-later-safe
  (implies (cp-order b (cons (list :later b) tr))
           (cp-both-erased b tr))
  :rule-classes nil)

(defthm cp-local-erasure-stable
  (implies (cp-erased role b tr)
           (cp-erased role b (cons e tr))))

(defthm cp-erasure-stable
  (implies (cp-both-erased b tr)
           (cp-both-erased b (cons e tr))))

;; These independent scans witness strict precedence. Each matched
;; event consumes one position before searching the older suffix.
(defun cp-completion-chain (b tr)
  (and (consp tr)
       (or (and (equal (car tr) (list :complete b))
                (cp-seen (list :match b) (cdr tr)))
           (cp-completion-chain b (cdr tr)))))

(defun cp-disposition-chain (role b tr)
  (and (consp tr)
       (or (and (cp-local-final role b (car tr))
                (cp-completion-chain b (cdr tr)))
           (cp-disposition-chain role b (cdr tr)))))

(defun cp-erasure-chain (role b tr)
  (and (consp tr)
       (or (and (cp-local-erase role b (car tr))
                (cp-disposition-chain role b (cdr tr)))
           (cp-erasure-chain role b (cdr tr)))))

(local
 (defthm cp-completion-evidence
   (implies (and (cp-order b tr) (cp-seen (list :complete b) tr))
            (cp-completion-chain b tr))
   :hints (("Goal" :induct (cp-order b tr)
            :in-theory (disable cp-local-step cp-both-erased cp-event-shape)))))

(local
 (defthm cp-disposition-evidence
   (implies (and (cp-order b tr) (cp-finalized role b tr))
            (cp-disposition-chain role b tr))
   :hints (("Goal" :induct (cp-order b tr)
            :in-theory (disable cp-local-erase cp-both-erased cp-event-shape)))))

(defthm cp-erasure-evidence
  (implies (and (cp-order b tr) (cp-erased role b tr))
           (cp-erasure-chain role b tr))
  :hints (("Goal" :induct (cp-order b tr)
           :in-theory (disable cp-local-final cp-both-erased cp-event-shape))))

(defthm cp-erasure-events-distinct
  (implies (cp-local-erase :client b e)
           (not (cp-local-erase :server b e)))
  :rule-classes nil)

(defthm cp-later-evidence
  (implies (cp-order b (cons (list :later b) tr))
           (and (cp-erasure-chain :client b tr)
                (cp-erasure-chain :server b tr)
                (not (equal (list :erase-client b) (list :erase-server b)))))
  :rule-classes nil)

(defthm cp-erasure-examples
  (let ((server-first '((:later :b)
                        (:erase-client :b) (:client-final :b :processed)
                        (:erase-server :b) (:server-final :b :constructed)
                        (:complete :b) (:match :b)))
        (client-first '((:later :b)
                        (:erase-server :b) (:server-final :b :abandoned)
                        (:match :other)
                        (:erase-client :b) (:client-final :b :timeout)
                        (:complete :b) (:match :b))))
    (and (cp-order :b server-first) (cp-both-erased :b (cdr server-first))
         (cp-order :b client-first) (cp-both-erased :b (cdr client-first))))
  :rule-classes nil)
