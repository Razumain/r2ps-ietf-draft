; Extra observations for separate histories. The FIDO2 side overapproximates
; publication by permitting even the signature from every finalize record.
(in-package "ACL2")
(include-book "mi-frame")
(include-book "response/origin")
(include-book "fido/server")

(defun mi-fi-view (xs)
  (if (atom xs) nil
    (let ((e (car xs)) (tail (mi-fi-view (cdr xs))))
      (cond ((eq (car e) :fi-issue) (cons (dy-fi-token (nth 5 e)) tail))
            ((fi-authenticated e)
             (cons (dy-fi-signed (nth 8 (nth 5 (nth 5 e)))) tail))
            ((eq (car e) :fi-fail)
             (cons (dy-fi-signed (nth 8 (nth 7 e))) tail))
            (t tail)))))
(defun mi-public (xs tr)
  (if (atom tr) (mi-fi-view xs)
    (if (eq (caar tr) :reply)
        (cons (cadddr (car tr)) (mi-public xs (cdr tr)))
      (mi-public xs (cdr tr)))))

(defthm mi-fi-entries
  (and (mi-entry (dy-fi-token tok))
       (mi-entry (dy-fi-signed sig)))
  :hints (("Goal" :in-theory (enable ds-check ds-op))))
(defthm mi-fi-frame
  (mi-frame (mi-fi-view xs))
  :hints (("Goal" :induct (mi-fi-view xs)
           :in-theory (disable mi-entry dy-fi-token dy-fi-signed fi-authenticated))))
(defthm mi-response-entry
  (mi-entry (ra-wire fix a iv))
  :hints (("Goal" :in-theory (e/d (ra-wire ra-input ra-ssk ds-op)
                                   (ra-field ra-digest)))))
(in-theory (disable mi-entry ra-emission ra-step ra-valid ra-profile ra-iv
                    ra-match ra-configured ra-at ra-wire ra-ssk ra-jws
                    ra-field dy-fi-signed dy-fi-token dy-derives ds-derives
                    dy-old ds-check derivable-p mi-rkey dy-opaque))
(defthm mi-sent-entry
  (implies (and (ra-step fix cfg e tr) (eq (car e) :reply))
           (mi-entry (cadddr e)))
  :hints (("Goal" :use (ra-server-step
                         (:instance mi-response-entry (a (caddr e))
                                    (iv (ra-iv (cadddr e)))))
           :in-theory (e/d (ra-emission) (mi-response-entry))))
  :rule-classes nil)
(defthm mi-public-frame
  (implies (ra-valid fix cfg tr) (mi-frame (mi-public xs tr)))
  :hints (("Goal" :induct (mi-public xs tr)
           :in-theory (enable ra-valid))
          (and stable-under-simplificationp
               '(:use ((:instance mi-sent-entry (tr (cdr tr)) (e (car tr)))))))
  :rule-classes nil)
(defthm mi-public-exact
  (implies (and (ra-valid fix cfg tr) (dy-old x))
           (let ((f (mi-public xs tr)))
             (and (iff (derivable-p x f) (ds-derives x f))
                  (iff (derivable-p x f) (dy-derives x f)))))
  :hints (("Goal" :use (mi-public-frame (:instance mi-exact (f (mi-public xs tr))))))
  :rule-classes nil)
(defthm mi-public-preserves
  (implies (ra-valid fix cfg tr)
           (let ((f (mi-public xs tr)))
             (and (not (derivable-p (ra-jws fix a) f))
                  (not (derivable-p (ra-input fix a) f))
                  (not (derivable-p (mi-rkey a) f))
                  (not (derivable-p (ra-ssk peer) f))
                  (not (derivable-p (dy-opaque kind obj) f))
                  (not (derivable-p (dy-fi-cek ka suite (dy-public-label nonce)
                                               (dy-public-label info)) f)))))
  :hints (("Goal" :use (mi-public-frame
                         (:instance mi-native-secrecy (f (mi-public xs tr)))
                         (:instance mi-no-jws (f (mi-public xs tr)))
                         (:instance mi-no-cek (f (mi-public xs tr))))
           :in-theory (disable dy-fi-cek dy-public-label)))
  :rule-classes nil)
