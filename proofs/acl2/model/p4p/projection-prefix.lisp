; Simultaneous cuts through the concrete SP/FI, response, device and
; publication projections. No target-dependent condition in admission.
(in-package "ACL2")
(include-book "projection")

(defun p4g-checked (fix cfg xs)
  (let ((tr (p4g-lane :service xs)))
    (and (p4g-schedule xs)
         (or (sp-trace-p tr) (fi-valid tr))
         (ra-valid fix cfg (p4g-lane :response xs)))))
(defun p4g-admitted (fix cfg xs)
  (and (p4g-checked fix cfg xs)
       (g3-outputs (p4g-lane :effect xs))))

(local (in-theory (disable ra-step sp-step-p fi-step g3-output
                           sp-lost sp-shapes sp-key sp-cek sp-data
                           derivable-p ds-check ds-derives dy-derives
                           p4g-frame p4g-view sp-frame mi-frame
                           mi-public g3-frame g3-extra g3-observer)))
(defthm p4g-before
  (implies (p4g-checked fix cfg xs) (p4g-checked fix cfg (cdr xs)))
  :hints (("Goal" :cases ((consp xs))
           :expand ((p4g-schedule xs)
                    (p4g-lane :service xs) (p4g-lane :response xs))
           :in-theory (enable fi-valid ra-valid sp-trace-p))))
(defthm p4g-prefix
  (implies (p4g-admitted fix cfg xs) (p4g-admitted fix cfg (nthcdr i xs)))
  :hints (("Goal" :induct (nthcdr i xs) :in-theory (disable p4g-checked p4g-cut))
          (and stable-under-simplificationp
               '(:expand ((p4g-lane :effect xs)) :in-theory
                 (e/d (g3-outputs) (p4g-checked p4g-cut))))))
(local (in-theory (disable p4g-lane p4g-cut p4g-schedule g3-outputs
                           sp-trace-p fi-valid ra-valid)))
(defthm p4g-ready
  (implies (p4g-admitted fix cfg xs)
           (let* ((tr (p4g-lane :service xs))
                  (pub (mi-public tr (p4g-lane :response xs))))
             (and (sp-shapes tr) (mi-frame pub)
                  (g3-outputs (g3-extra (p4g-lane :effect xs) s prior
                                        (p4g-lane :device xs) pub)))))
  :hints (("Goal" :use ((:instance mi-public-frame (tr (p4g-lane :response xs))
                                     (xs (p4g-lane :service xs))))
           ))
  :rule-classes nil)

; Old query sorts use the same declarative relation and executable
; checker as G3s on this *joined* frame. DH cases retain p4g-deduction.
(defthm p4g-correspondence
  (implies (and (p4g-admitted fix cfg xs) (dy-old x))
           (let* ((cut (nthcdr i xs)) (v (p4g-view s prior cut))
                  (f (p4g-frame s prior cut)))
             (and (iff (dy-derives x v) (derivable-p x v))
                  (iff (derivable-p x v) (ds-derives x f))
                  (equal (derivable-p x f) (ds-check x f)))))
  :hints (("Goal"
           :use (p4g-prefix
                 (:instance p4g-ready (xs (nthcdr i xs)))
                 (:instance p4g-deduction (xs (nthcdr i xs)))
                 (:instance ds-iff (frame (p4g-frame s prior (nthcdr i xs))))
                 (:instance g3-complete-frame
                            (xs (g3-extra (p4g-lane :effect (nthcdr i xs))
                                          s prior (p4g-lane :device (nthcdr i xs))
                                          (mi-public (p4g-lane :service (nthcdr i xs))
                                                     (p4g-lane :response (nthcdr i xs)))))
                            (tr (p4g-lane :service (nthcdr i xs))))
                 (:instance dy-legacy-exact (f (p4g-frame s prior (nthcdr i xs)))))
           :in-theory (e/d (p4g-frame g3-observer)
                           (p4g-admitted dy-old ds-all-ready dy-old-frame))))
  :rule-classes nil)
(defthm p4g-g3s
  (implies (and (p4g-admitted fix cfg xs)
                (not (sp-lost sid (p4g-lane :service (nthcdr i xs)))))
           (let ((v (p4g-view s prior (nthcdr i xs))))
             (and (not (derivable-p (sp-key sid) v))
                  (not (derivable-p (sp-cek sid) v))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data sid d) v))))))
  :hints (("Goal"
           :use (p4g-prefix
                 (:instance p4g-ready (xs (nthcdr i xs)))
                 (:instance p4g-deduction (x (sp-key sid)) (xs (nthcdr i xs)))
                 (:instance p4g-deduction (x (sp-cek sid)) (xs (nthcdr i xs)))
                 (:instance p4g-deduction (x (sp-data sid d)) (xs (nthcdr i xs)))
                 (:instance g3-prefix
                            (xs (g3-extra (p4g-lane :effect (nthcdr i xs))
                                          s prior (p4g-lane :device (nthcdr i xs))
                                          (mi-public (p4g-lane :service (nthcdr i xs))
                                                     (p4g-lane :response (nthcdr i xs)))))
                            (tr (p4g-lane :service (nthcdr i xs)))))
           :in-theory (e/d (p4g-frame g3-observer) (p4g-admitted))))
  :rule-classes nil)
(defthm p4g-response-g3s
  (implies (and (p4g-admitted fix cfg xs)
                (not (member-equal '(:server-control :ctx)
                                   (p4g-lane :service (nthcdr i xs)))))
           (let ((v (p4g-view s prior (nthcdr i xs))))
             (and (not (derivable-p (mi-rkey a) v))
                  (not (derivable-p (ra-input fix a) v)))))
  :hints (("Goal"
           :use (p4g-prefix
                 (:instance p4g-ready (xs (nthcdr i xs)))
                 (:instance p4g-deduction (x (mi-rkey a)) (xs (nthcdr i xs)))
                 (:instance p4g-deduction (x (ra-input fix a)) (xs (nthcdr i xs)))
                 (:instance g3-reply (effects (p4g-lane :effect (nthcdr i xs)))
                            (device (p4g-lane :device (nthcdr i xs)))
                            (responses (p4g-lane :response (nthcdr i xs)))
                            (tr (p4g-lane :service (nthcdr i xs)))))
           :in-theory (e/d (p4g-frame) (mi-rkey ra-input))))
  :rule-classes nil)
