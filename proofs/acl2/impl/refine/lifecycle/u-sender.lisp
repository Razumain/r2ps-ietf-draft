;; Derive the sender identity and sid match on the selected spine
;; directly from the packet obligations, before invoking simulation.
(in-package "ACL2")
(include-book "u-source")
(include-book "../direct")

(local (in-theory (disable r-label r-sign-row ul-sign-kind ul-kind r-block
                   r-accepted ul-block ul-fold ul-order ul-filter sp-frame sp-box)))

(defun ul-clean (entries)
  (if (atom entries) t
    (and (not (eq (caar entries) :other)) (ul-clean (cdr entries)))))

(local
 (defthm ul-clean-prefix
   (implies (ul-clean (ul-spine client xs))
            (sp-protected :c1 (r-alpha "opaque" client :c1 clock xs)))
   :hints (("Goal" :induct (ul-spine client xs)
            :in-theory (enable sp-protected sp-honest)))))

(local
 (defthm ul-unmatched
   (implies (and (equal (ul-spine client xs) (ul-front first final send))
                 (ul-packet row nil (r-alpha "opaque" client :c1 nil xs)))
            (r-earlier "opaque" client row xs))
   :hints (("Goal" :use ((:instance ul-clean-prefix (clock nil))
                        (:instance r-no-unmatched-accept (c :c1) (clock nil) (mech "opaque")))
            :in-theory (e/d (ul-packet r-accept-prefix sp-protected sp-target r-request)
                             (r-earlier ul-spine r-envelope r-iv r-n r-alpha ul-clean-prefix))))
   :rule-classes nil))

(local
 (defthm ul-emission
   (let ((sender (rx-emission "opaque" client row xs)))
     (implies (r-earlier "opaque" client row xs)
              (and (member-equal (cons :send sender) (ul-spine client xs))
                   (equal (r-label sender) (r-label row)))))
   :hints (("Goal" :induct (rx-emission "opaque" client row xs)
            :in-theory (e/d (ul-kind) (h-login ul-lapse))))))

(local
 (defthm ul-sid-label
   (equal (nth 6 (r-label row)) (ul-sid row))
   :hints (("Goal" :in-theory (e/d (r-label ul-sid)
              (h-registered wp-get wp-payload r2ps-compact-split))))))

(defthm ul-sender
  (implies (and (equal (ul-spine client xs) (ul-front first final send))
                (ul-packet row nil (r-alpha "opaque" client :c1 nil xs)))
           (and (equal (r-label send) (r-label row))
                (equal (ul-sid send) (ul-sid row))))
  :hints (("Goal" :use (ul-unmatched ul-emission ul-sid-label
                         (:instance ul-sid-label (row send)))
           :in-theory (disable ul-sid ul-sid-label r-earlier ul-emission
                        rx-emission ul-spine ul-packet r-alpha)))
  :rule-classes nil)
