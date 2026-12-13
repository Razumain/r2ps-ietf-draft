;; One cycle needs no clock map, phase, header, IV or prior-id checks.
;; Keep arbitrary intervening concrete rows that stutter at this client.
(in-package "ACL2")
(include-book "u-unified")

(defun ul-spine (client xs)
  (if (atom xs) nil
    (let ((k (ul-kind client (car xs))) (tail (ul-spine client (cdr xs))))
      (if k (cons (cons k (cadar xs)) tail) tail))))

(defun ul-roll (entries)
  (if (atom entries) (ul-zero)
    (ul-next (caar entries) (cdar entries) (ul-roll (cdr entries)))))
(defun ul-check (entries clock)
  (if (atom entries) t
    (and (ul-discipline (caar entries) (cdar entries) (ul-roll (cdr entries)) clock)
         (ul-check (cdr entries) clock))))

(local (defthm ul-ignore
  (and (equal (ul-next nil row s) s) (ul-discipline nil row s clock))))
(local (in-theory (disable ul-next ul-discipline ul-kind ul-zero)))

(defthm ul-filter
  (and (equal (ul-fold client xs) (ul-roll (ul-spine client xs)))
       (equal (ul-order client clock xs) (ul-check (ul-spine client xs) clock)))
  :hints (("Goal" :induct (ul-spine client xs))))

(defun ul-front (first final send)
  (list (cons :send send) (cons :finish final) (cons :start first)))

;; Raw representation facts. Only a *pair* of nonce draws needs to
;; differ in this projection: the opening and the service operation.
(defun ul-fields (first final send row)
  (let ((n (h-get :nonce (h-get :req first)))
        (m (h-get :nonce (h-get :req row)))
        (sid (ul-id final)) (end (ul-end final)))
    (and n m (not (equal n m))
         (ul-session final) (equal (h-get :task (ul-session final)) "sign")
         (stringp sid) (not (equal sid ""))
         (equal sid (ul-sid send)) (equal sid (ul-sid row))
         (natp end) (< 8 end))))

(defthm ul-one-check
  (let ((entries (cons (cons :sign row) (ul-front first final send))))
    (implies (ul-fields first final send row)
             (and (ul-check entries nil)
                  (equal (ul-time (ul-roll entries)) 10))))
  :hints (("Goal" :in-theory (e/d (ul-next ul-discipline ul-zero ul-fields
                                    ul-open ul-admit ul-emit ul-commit
                                    h-get h-map)
                           (ul-id ul-session ul-end ul-sid ul-a ul-b))))
  :rule-classes nil)

(defun ul-before-sign (entries)
  (if (atom entries) t
    (and (not (eq (caar entries) :sign)) (ul-before-sign (cdr entries)))))

(defthm ul-first-packet
  (implies (ul-before-sign (ul-spine client xs))
           (ul-origin client clock xs))
  :hints (("Goal" :induct (ul-spine client xs) :in-theory (disable ul-packet))))

(defun ul-single (initial client xs first final send row)
  (and (r-concrete initial (cons (list :rx row) xs))
       (eq (ul-kind client (list :rx row)) :sign)
       (equal (ul-spine client xs) (ul-front first final send))
       (ul-fields first final send row)
       (ul-packet row nil (r-alpha "opaque" client :c1 nil xs))))

(defthm ul-single-history
  (let ((ys (cons (list :rx row) xs)))
    (implies (ul-single initial client xs first final send row)
             (and (ul-history initial client nil ys)
                  (equal (ul-time (ul-fold client ys)) 10))))
  :hints (("Goal" :use (ul-one-check (:instance ul-first-packet (clock nil)))
           :in-theory (disable ul-check ul-roll ul-time ul-fields
                               ul-packet r-alpha r-concrete)))
  :rule-classes nil)
