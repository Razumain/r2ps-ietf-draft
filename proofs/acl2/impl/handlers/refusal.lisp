;; E1 and E2. A refusal may consume an authentication attempt but cannot
;; admit a session, install a credential or dispatch the private service.
(in-package "ACL2")
(include-book "effects")

(defund h-refusal-shape (d)
  (declare (xargs :guard t))
  (implies (equal (h-get :body d) *h-refusal*)
           (or (eq (h-get :op d) :deny)
               (and (eq (h-get :op d) :finish)
                    (not (h-get :session (h-get :args d)))))))

(local
 (defthm h-zero-stop
   (h-refusal-shape (h-stop ledger terminal))
   :hints (("Goal" :in-theory (enable h-refusal-shape h-get h-map h-plan)))))

(local (in-theory (disable h-stop)))

(local
 (defthm h-refusal-of-plan
   (equal (h-refusal-shape (h-plan op args body))
          (implies (equal body *h-refusal*)
                   (or (eq op :deny)
                       (and (eq op :finish) (not (h-get :session args))))))
   :hints (("Goal" :in-theory (enable h-refusal-shape)))))

(local
 (defthm h-success-prefix
   (implies (not (equal (str::explode (str::implode chars)) (str::explode *h-refusal*)))
            (not (equal (str::implode chars) *h-refusal*)))
   :hints (("Goal" :in-theory (disable str::explode-of-implode)))))

(local
 (defthm h-typed-finish
   (h-refusal-shape (h-admission st req now obs run key ledger terminal pdata))
   :hints (("Goal" :in-theory (enable h-admission)))))

(local
 (defthm h-start-refusal
   (h-refusal-shape (h-start st req now obs))
   :hints (("Goal" :in-theory (enable h-start h-first-body)))))

(local
 (defthm h-ke3-refusal
   (h-refusal-shape (h-ke3 st req now obs))
   :hints (("Goal" :in-theory (enable h-ke3)))))

(local
 (defthm h-assertion-refusal
   (h-refusal-shape (h-assertion st req now obs))
   :hints (("Goal" :in-theory (enable h-assertion)))))

(local
 (defthm h-sign-refusal
   (h-refusal-shape (h-sign st req now obs))
   :hints (("Goal" :in-theory (enable h-sign)))))

(local
 (defthm h-installation-refusal
   (h-refusal-shape (h-installation st req now obs))
   :hints (("Goal" :in-theory (enable h-installation)))))

(defthm h-refusal-effects
  (h-refusal-shape (h-decide st req now obs expected))
  :hints (("Goal" :in-theory (enable h-decide h-exchange))))

(defthm h-refusal-frame
  (let* ((d (h-decide st req now obs expected)) (args (h-get :args d))
         (post (h-commit st req d)))
    (implies (equal (h-get :body d) *h-refusal*)
             (or (equal post st)
                 (and (eq (h-get :op d) :finish)
                      (not (h-get :session args))
                      (equal post (h-finish st req args))))))
  :hints (("Goal" :use h-refusal-effects
           :in-theory (e/d (h-refusal-shape h-commit) (h-refusal-effects))))
  :rule-classes nil)
