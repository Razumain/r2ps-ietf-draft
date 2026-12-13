; G3s/G3f, GOALS 710-714 and 724-735. Prefix arguments are the
; independently observed projections through the same cut. All effects
; are retained, even ones that violate the assumed disclosure interface.
(in-package "ACL2")
(include-book "g3-frame")

(defthm g3-published
  (implies (mi-frame pub) (g3-outputs pub))
  :hints (("Goal" :induct (mi-frame pub)
           :in-theory (enable mi-frame g3-outputs g3-output))))

(defthm g3-initial
  (g3-outputs (cp-initial s prior))
  :hints (("Goal" :induct (cp-initial s prior)
           :in-theory (enable cp-initial cp-effective cp-effective-at cp-raw
                              g3-outputs g3-output dy-old ds-op))))

(defthm g3-device-event
  (g3-outputs (cp-view s e))
  :hints (("Goal" :in-theory
           (enable cp-view cp-traffic cp-effective-at cp-channel-at cp-raw
                   cp-snapshot sp-pub sp-cap g3-outputs g3-output dy-old ds-op))))

(defthm g3-device
  (g3-outputs (cp-frame s prior device))
  :hints (("Goal" :induct (cp-frame s prior device)
           :in-theory (e/d (cp-frame) (cp-view cp-initial)))))

(defthm g3-disclosure
  (implies (and fs (cp-tail-ok b (cons e post)))
           (g3-outputs (cp-late-view b fs e post)))
  :hints (("Goal" :use ((:instance cp-disclosure-timing (tr post)))
           :in-theory (e/d (cp-late-view cp-remaining cp-snapshot cp-ake
                            g3-outputs g3-output dy-old ds-op sp-pub)
                           (cp-both-erased cp-disclosure cp-tail-ok)))))

(defthm g3-disclosures
  (implies (and fs (cp-tail-ok b post))
           (g3-outputs (cp-late b fs post)))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (e/d (cp-late cp-tail-ok)
                           (cp-disclosure cp-late-view cp-order cp-step)))
          ("Subgoal *1/2" :use ((:instance g3-disclosure (e (car post))
                                  (post (cdr post)))))))

; The same projection admits the initial public setup, any past
; permitted results and the later observed policy outputs. Effects
; include public framing and visible outcomes. The producer must give
; actual terms, respecting the existing public/private sort boundary.
(defun g3-extra (effects s prior device pub)
  (append effects (cp-frame s prior device) pub))

(defun g3-observer (effects s prior device pub tr)
  (g3-frame (g3-extra effects s prior device pub) tr))

(in-theory (disable g3-frame g3-outputs mi-frame cp-frame cp-late cp-tail-ok
                    sp-valid sp-shapes sp-trace-p sp-ordinary sp-lost
                    sp-frame sp-owner sp-before sp-key sp-cek sp-data
                    derivable-p ds-check cp-matched))

(defthm g3-extra-ok
  (implies (and (g3-outputs effects) (mi-frame pub))
           (g3-outputs (g3-extra effects s prior device pub))))

; A release never disappears due to an erasure, denied operation or a
; later policy check. No g3-outputs assumption is used in this lemma.
(defthm g3-visible
  (iff (member-equal x (g3-observer effects s prior device pub tr))
       (or (member-equal x effects)
           (member-equal x (cp-frame s prior device))
           (member-equal x pub)
           (member-equal x (sp-frame tr))))
  :hints (("Goal" :in-theory (enable g3-frame))))

(defthm g3-prior-visible
  (implies (member-equal r prior)
           (member-equal (cp-effective s r) (g3-observer effects s prior device pub tr)))
  :hints (("Goal" :use ((:instance cp-effective-source (tr device)))
           :in-theory (disable cp-effective cp-effective-source g3-observer)))
  :rule-classes nil)

(defthm g3-snapshot-visible
  (implies (member-equal (cp-leak s) device)
           (let ((obs (g3-observer effects s prior device pub tr)))
             (and (member-equal (list :oprf-material (car s)) obs)
                  (member-equal (list :records (car s) (caddr s)) obs))))
  :hints (("Goal" :use ((:instance cp-discloses-snapshot (tr device)))
           :in-theory (disable g3-observer)))
  :rule-classes nil)

; Every chronological prefix of a V1 service history. The OPAQUE
; establishment interface is ideal. No probability of guessing is assumed.
(defthm g3-ordinary
  (implies (and (sp-valid tr p) (sp-ordinary sid (nthcdr i tr))
                (mi-frame pub) (g3-outputs effects))
           (let ((obs (g3-observer effects s prior device pub (nthcdr i tr))))
             (and (not (derivable-p (sp-key sid) obs))
                  (not (derivable-p (sp-cek sid) obs))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data sid d) obs))))))
  :hints (("Goal" :use (sp-valid-at-trace
                         (:instance sp-trace-shaped (tr (nthcdr i tr)))
                         (:instance g3-prefix (xs (g3-extra effects s prior device pub))
                                    (tr (nthcdr i tr))))
           :in-theory (e/d (sp-ordinary sp-lost sp-honest) (g3-extra))))
  :rule-classes nil)

; Combined C5 disclosure only. Both long-term roles and the snapshot
; must actually occur. Prefixes include the commitments already made
; in the extension and preserve the earlier service observations.
(defun g3-later (effects s prior device pub tr b fs post)
  (g3-frame (append (cp-late b fs post) (g3-extra effects s prior device pub)) tr))

(defthm g3-later-disclosed
  (implies (cp-full-disclosure b post)
           (cp-disclosed b (g3-later effects s prior device pub tr b fs post)))
  :hints (("Goal" :use cp-late-material
           :in-theory (e/d (g3-frame cp-disclosed) (cp-ake cp-full-disclosure g3-extra))))
  :rule-classes nil)

(defthm g3-combined
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post)
                (cp-full-disclosure b post) (mi-frame pub) (g3-outputs effects))
           (let ((obs (g3-later effects s prior device pub tr b fs (nthcdr i post))))
             (and (not (derivable-p (sp-key (car b)) obs))
                  (not (derivable-p (sp-cek (car b)) obs))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data (car b) d) obs))))))
  :hints (("Goal" :use (cp-matched-intact
                         (:instance cp-any-prefix (n i))
                         (:instance g3-prefix
                           (xs (append (cp-late b fs (nthcdr i post))
                                       (g3-extra effects s prior device pub)))
                           (sid (car b))))
           :in-theory (disable cp-full-disclosure g3-extra)))
  :rule-classes nil)
