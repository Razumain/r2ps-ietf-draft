; W1.7 ground checks. Each service result is observed by the same
; receiver used for the all-traces proofs. Reset state per call.
(in-package "ACL2")
(include-book "receiver")
(defthm rw-envelope-one-success
  (and (rw-observed :one :success :s384 nil)
       (rw-observed :one :success :mixed nil))
  :rule-classes nil)
(defthm rw-envelope-one-error
  (and (rw-observed :one :error :s384 nil)
       (rw-observed :one :error :mixed nil))
  :rule-classes nil)
(defthm rw-delay-one
  (rw-observed :one :success :mixed t)
  :rule-classes nil)
(defthm rw-envelope-opq-success
  (and (rw-observed :opq :success :s384 nil)
       (rw-observed :opq :success :mixed nil))
  :rule-classes nil)
(defthm rw-envelope-opq-error
  (and (rw-observed :opq :error :s384 nil)
       (rw-observed :opq :error :mixed nil))
  :rule-classes nil)
(defthm rw-delay-opq
  (rw-observed :opq :success :mixed t)
  :rule-classes nil)
(defthm rw-envelope-platform-success
  (and (rw-observed :platform :success :s384 nil)
       (rw-observed :platform :success :mixed nil))
  :rule-classes nil)
(defthm rw-envelope-platform-error
  (and (rw-observed :platform :error :s384 nil)
       (rw-observed :platform :error :mixed nil))
  :rule-classes nil)
(defthm rw-delay-platform
  (rw-observed :platform :success :mixed t)
  :rule-classes nil)
(defthm rw-envelope-managed-success
  (and (rw-observed :managed :success :s384 nil)
       (rw-observed :managed :success :mixed nil))
  :rule-classes nil)
(defthm rw-envelope-managed-error
  (and (rw-observed :managed :error :s384 nil)
       (rw-observed :managed :error :mixed nil))
  :rule-classes nil)
(defthm rw-delay-managed
  (rw-observed :managed :success :mixed t)
  :rule-classes nil)
(defun rw-service (mode)
  (let* ((id (list mode :success :mixed nil))
         (q (rw-request t (rw-map :mixed))) (rec (rw-server id :mixed q)))
    (and (fw-served id) (rw-observed mode :success :mixed nil)
         (equal (nth 2 q) :2fa) (equal (nth 4 q) :sign) (equal (nth 3 q) "sid")
         (equal (nth 6 rec) '(:dispatch 2 :v1 :sign))
         (equal (car (nth 5 rec)) (car (rw-rows 2 t t :mixed))))))
(defthm rw-g2two
  (and (rw-service :platform) (rw-service :managed))
  :rule-classes nil)
(defthm rw-g5f
  (and (rw-service :platform) (rw-service :managed)
       (fw-open-ok '(:platform :success :mixed nil))
       (fw-open-ok '(:managed :success :mixed nil)))
  :rule-classes nil)
(defthm rw-transport
  (let* ((m (rw-map :mixed)) (q (rw-request nil m))
         (s (list (list :send q 102) '(:tick 100)))
         (post (cons '(:transport 100 1) s)))
    (and (rb-valid t nil post) (ra-pending 1 s) (ra-closed 1 post)
         (not (ra-pending 1 post)) (equal (w17-occurrences :transport post) 1)
         (equal (w17-occurrences :deliver post) 0)
         (equal (w17-occurrences :accept post) 0)))
  :rule-classes nil)
