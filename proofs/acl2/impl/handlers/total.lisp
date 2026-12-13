;; Total byte entry points, including arbitrary ill-shaped ACL2 inputs.
(in-package "ACL2")
(include-book "handlers")

(defund h-output-p (st result)
  (declare (xargs :guard t))
  (and (true-listp result) (equal (len result) 2)
       (consp result) (consp (cdr result))
       (if (h-state-p st) (h-state-p (car result)) (equal (car result) st))
       (or (stringp (cadr result)) (keywordp (cadr result)))))

(defthm h-state-expire
  (implies (h-state-p st) (h-state-p (h-expire st req now)))
  :hints (("Goal" :in-theory (enable h-expire))))

(defthm h-state-stage
  (implies (h-state-p st) (h-state-p (h-stage st req now)))
  :hints (("Goal" :in-theory (enable h-stage))))

(defthm h-reply-total
  (or (stringp (h-reply st req now obs plan)) (keywordp (h-reply st req now obs plan)))
  :hints (("Goal" :in-theory (e/d (h-reply) (keywordp))))
  :rule-classes nil)

(defthm h-process-total
  (implies (h-state-p st) (h-output-p st (h-process st req now obs expected)))
  :hints (("Goal" :in-theory (e/d (h-process h-output-p) (keywordp))
           :use ((:instance h-reply-total
                     (plan (h-decide (h-stage st req now) req now obs expected))))))
  :rule-classes nil)

(defthm h-handle-as-total
  (h-output-p st (h-handle-as st wire now obs expected))
  :hints (("Goal" :in-theory (e/d (h-handle-as h-replay-error h-output-p)
                                    (keywordp))
           :use (h-read-type
                 (:instance h-process-total (req (h-read st wire now obs)))))))

(defthm h-handle-total
  (h-output-p st (h-handle st wire now obs))
  :hints (("Goal" :in-theory (enable h-handle))))

(defthm h-opaque-create-evaluate-total
  (h-output-p st (h-opaque-create-evaluate st wire now obs))
  :hints (("Goal" :in-theory (enable h-opaque-create-evaluate))))

(defthm h-opaque-create-finalize-total
  (h-output-p st (h-opaque-create-finalize st wire now obs))
  :hints (("Goal" :in-theory (enable h-opaque-create-finalize))))

(defthm h-fido-create-challenge-total
  (h-output-p st (h-fido-create-challenge st wire now obs))
  :hints (("Goal" :in-theory (enable h-fido-create-challenge))))

(defthm h-fido-create-finalize-total
  (h-output-p st (h-fido-create-finalize st wire now obs))
  :hints (("Goal" :in-theory (enable h-fido-create-finalize))))

(defthm h-opaque-registration-evaluate-total
  (h-output-p st (h-opaque-registration-evaluate st wire now obs))
  :hints (("Goal" :in-theory (enable h-opaque-registration-evaluate))))

(defthm h-opaque-registration-finalize-total
  (h-output-p st (h-opaque-registration-finalize st wire now obs))
  :hints (("Goal" :in-theory (enable h-opaque-registration-finalize))))

(defthm h-fido-registration-challenge-total
  (h-output-p st (h-fido-registration-challenge st wire now obs))
  :hints (("Goal" :in-theory (enable h-fido-registration-challenge))))

(defthm h-fido-registration-finalize-total
  (h-output-p st (h-fido-registration-finalize st wire now obs))
  :hints (("Goal" :in-theory (enable h-fido-registration-finalize))))

(defthm h-opaque-update-evaluate-total
  (h-output-p st (h-opaque-update-evaluate st wire now obs))
  :hints (("Goal" :in-theory (enable h-opaque-update-evaluate))))

(defthm h-opaque-update-finalize-total
  (h-output-p st (h-opaque-update-finalize st wire now obs))
  :hints (("Goal" :in-theory (enable h-opaque-update-finalize))))

(defthm h-fido-update-challenge-total
  (h-output-p st (h-fido-update-challenge st wire now obs))
  :hints (("Goal" :in-theory (enable h-fido-update-challenge))))

(defthm h-fido-update-finalize-total
  (h-output-p st (h-fido-update-finalize st wire now obs))
  :hints (("Goal" :in-theory (enable h-fido-update-finalize))))

(defthm h-sign-service-total
  (h-output-p st (h-sign-service st wire now obs))
  :hints (("Goal" :in-theory (enable h-sign-service))))

(defthm h-error-response-total
  (h-output-p st (h-error-response st wire now obs))
  :hints (("Goal" :in-theory (enable h-error-response))))
