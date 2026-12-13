;; Derive the sender and session-id match from the two W7.4 envelope
;; obligations, before the schedule proof. Keep the actual signing label.
(in-package "ACL2")
(include-book "spine")
(include-book "../direct")

(local (in-theory (disable r-label r-sign-row uf-sign-kind uf-kind r-block
                   r-accepted r-request sp-frame sp-box r-n r-iv r-earlier)))

(local
 (defthm uf-no-exposure
   (and (not (member-equal '(:sign-access :c1) (uf-chunk k row tr)))
        (not (member-equal '(:extract-device :c1) (uf-chunk k row tr))))
   :hints (("Goal" :in-theory (e/d (uf-chunk r-task-view r-fido-start r-fido-finish
                                      r-touch r-request)
                           (fi-slot fi-outer fi-token fi-assertion fi-ka fi-uv h-pending))))))

(local
 (defthm uf-protected
   (implies (uf-clean (uf-spine client xs))
            (sp-protected :c1 (r-alpha "fido2" client :c1 nil xs)))
   :hints (("Goal" :induct (uf-spine client xs)
            :in-theory (e/d (sp-protected sp-honest) (uf-chunk))))))

(defthm uf-target
  (implies (equal (uf-spine client xs) (uf-front first final send))
           (sp-target (r-request :accept :c1 row nil)
                      (r-accept-prefix "fido2" client :c1 nil row xs)))
  :hints (("Goal" :use uf-protected
           :in-theory (e/d (sp-target sp-protected r-accept-prefix r-request)
                            (uf-protected uf-spine r-alpha))))
  :rule-classes nil)

(local
 (defthm uf-emission
   (let ((sender (rx-emission "fido2" client row xs)))
     (implies (r-earlier "fido2" client row xs)
              (and (member-equal (cons :send sender) (uf-spine client xs))
                   (equal (r-label sender) (r-label row)))))
   :hints (("Goal" :induct (rx-emission "fido2" client row xs)
            :in-theory (e/d (uf-kind r-earlier) (h-login ul-lapse))))))

(local
 (defthm uf-sid-label
   (equal (nth 6 (r-label row)) (ul-sid row))
   :hints (("Goal" :in-theory (e/d (r-label ul-sid)
              (h-registered wp-get wp-payload r2ps-compact-split))))))

(defthm uf-sender
  (implies (and (equal (uf-spine client xs) (uf-front first final send))
                (ul-packet row nil (r-alpha "fido2" client :c1 nil xs)))
           (and (equal (r-label send) (r-label row))
                (equal (ul-sid send) (ul-sid row))))
  :hints (("Goal" :use (uf-target
                         (:instance r-no-unmatched-accept (c :c1) (clock nil) (mech "fido2"))
                         uf-emission uf-sid-label (:instance uf-sid-label (row send)))
           :in-theory (e/d (ul-packet r-accept-prefix)
                           (sp-target r-envelope ul-sid uf-sid-label uf-emission
                            rx-emission uf-spine r-alpha))))
  :rule-classes nil)
