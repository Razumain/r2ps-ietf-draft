; GOALS 724 and 1338, provisional P2. The map has a real handoff
; component. Preserve its presence, key order and multiplicity, even
; on malformed state. Only its application-owned contents are cleared.
(in-package "ACL2")
(include-book "../../impl/handlers/dispatch")

(defun ph-clear (st)
  (if (atom st) st
    (cons (if (and (consp (car st)) (eq (caar st) :dispatch))
              (cons :dispatch nil) (car st))
          (ph-clear (cdr st)))))
(defthm ph-maps (equal (alistp (ph-clear st)) (alistp st)))
(defthm ph-keys (equal (strip-cars (ph-clear st)) (strip-cars st)))
(defthm ph-idempotent (equal (ph-clear (ph-clear st)) (ph-clear st)))
(local
 (defthm ph-assoc
   (implies (not (equal k :dispatch))
            (equal (assoc-equal k (ph-clear st)) (assoc-equal k st)))
   :hints (("Goal" :induct (ph-clear st)))))
(defthm ph-lookup
  (implies (not (equal k :dispatch))
           (equal (h-get k (ph-clear st)) (h-get k st)))
  :hints (("Goal" :in-theory (enable h-get h-map))))
(defthm ph-no-handoff
  (not (h-get :dispatch (ph-clear st)))
  :hints (("Goal" :induct (ph-clear st) :in-theory (enable h-get h-map))))
(local
 (defthm ph-delete-commutes
   (equal (h-drop k (ph-clear st)) (ph-clear (h-drop k st)))
   :hints (("Goal" :induct (ph-clear st) :in-theory (enable h-drop)))))
(local (defthm ph-nil (equal (h-drop k nil) nil)
  :hints (("Goal" :in-theory (enable h-drop)))))
(defthm ph-put
  (implies (not (equal k :dispatch))
           (equal (h-put k v (ph-clear st)) (ph-clear (h-put k v st))))
  :hints (("Goal" :in-theory (enable h-put h-map))))
(defthm ph-application
  (equal (ph-clear (h-put :dispatch v st))
         (cons (cons :dispatch nil) (ph-clear (h-drop :dispatch (h-map st)))))
  :hints (("Goal" :in-theory (enable h-put))))
(local (in-theory (disable ph-clear)))
(defthm ph-delete
  (implies (not (equal k :dispatch))
           (equal (h-delete k id (ph-clear st)) (ph-clear (h-delete k id st))))
  :hints (("Goal" :in-theory (enable h-delete))))
(defthm ph-store
  (implies (not (equal k :dispatch))
           (equal (h-store k id v (ph-clear st)) (ph-clear (h-store k id v st))))
  :hints (("Goal" :in-theory (enable h-store))))
(defthm ph-row
  (implies (not (equal k :dispatch))
           (equal (h-row k id (ph-clear st)) (h-row k id st)))
  :hints (("Goal" :in-theory (enable h-row))))
(defthm ph-map
  (equal (h-map (ph-clear st)) (ph-clear (h-map st)))
  :hints (("Goal" :in-theory (enable h-map ph-clear))))
(defthm ph-dispatch
  (equal (ph-clear (h-put :dispatch v (ph-clear st)))
         (ph-clear (h-put :dispatch v st))))

(defthm ph-field-map-p
  (equal (h-field-map-p (ph-clear st))
         (h-field-map-p st))
  :hints (("Goal" :in-theory (enable h-field-map-p))))
(defthm ph-state-p
  (equal (h-state-p (ph-clear st))
         (h-state-p st))
  :hints (("Goal" :in-theory (enable h-state-p))))
(defthm ph-replay-key
  (equal (h-replay-key (ph-clear st) req)
         (h-replay-key st req))
  :hints (("Goal" :in-theory (enable h-replay-key))))
(defthm ph-replay-error
  (equal (h-replay-error (ph-clear st) req now)
         (h-replay-error st req now))
  :hints (("Goal" :in-theory (enable h-replay-error))))
(defthm ph-insert
  (equal (h-insert (ph-clear st) req now)
         (ph-clear (h-insert st req now)))
  :hints (("Goal" :in-theory (enable h-insert))))
(defthm ph-evict
  (equal (h-evict slot (ph-clear st))
         (ph-clear (h-evict slot st)))
  :hints (("Goal" :in-theory (enable h-evict))))
(defthm ph-pending
  (equal (h-pending (ph-clear st) req)
         (h-pending st req))
  :hints (("Goal" :in-theory (enable h-pending))))
(defthm ph-save
  (equal (h-save (ph-clear st) req run)
         (ph-clear (h-save st req run)))
  :hints (("Goal" :in-theory (enable h-save))))
(defthm ph-finish
  (equal (h-finish (ph-clear st) req args)
         (ph-clear (h-finish st req args)))
  :hints (("Goal" :in-theory (enable h-finish))))
(defthm ph-swap
  (equal (h-swap (ph-clear st) req record)
         (ph-clear (h-swap st req record)))
  :hints (("Goal" :in-theory (enable h-swap))))
(defthm ph-commit
  (equal (ph-clear (h-commit (ph-clear st) req plan))
         (ph-clear (h-commit st req plan)))
  :hints (("Goal" :in-theory (enable h-commit))))
(defthm ph-registered
  (equal (h-registered (ph-clear st) req)
         (h-registered st req))
  :hints (("Goal" :in-theory (enable h-registered))))
(defthm ph-ledger
  (equal (h-ledger (ph-clear st) req)
         (h-ledger st req))
  :hints (("Goal" :in-theory (enable h-ledger))))
(defthm ph-active-slot
  (equal (h-active-slot (ph-clear st) req)
         (h-active-slot st req))
  :hints (("Goal" :in-theory (enable h-active-slot))))
(defthm ph-current
  (equal (h-current (ph-clear st) req run now)
         (h-current st req run now))
  :hints (("Goal" :in-theory (enable h-current))))
(defthm ph-update-authority
  (equal (h-update-authority (ph-clear st) req now)
         (h-update-authority st req now))
  :hints (("Goal" :in-theory (enable h-update-authority))))
(defthm ph-session-ok
  (equal (h-session-ok (ph-clear st) req now)
         (h-session-ok st req now))
  :hints (("Goal" :in-theory (enable h-session-ok))))
(defthm ph-operation
  (equal (h-operation (ph-clear st) req)
         (h-operation st req))
  :hints (("Goal" :in-theory (enable h-operation))))
(defthm ph-live-grant
  (equal (h-live-grant (ph-clear st) req now)
         (h-live-grant st req now))
  :hints (("Goal" :in-theory (enable h-live-grant))))
(defthm ph-other-login-live
  (equal (h-other-login-live (ph-clear st) req now)
         (h-other-login-live st req now))
  :hints (("Goal" :in-theory (enable h-other-login-live))))
(defthm ph-authority-error
  (equal (h-authority-error (ph-clear st) req now expected)
         (h-authority-error st req now expected))
  :hints (("Goal" :in-theory (enable h-authority-error))))
(defthm ph-policy-slot
  (equal (h-policy-slot (ph-clear st) req)
         (h-policy-slot st req))
  :hints (("Goal" :in-theory (enable h-policy-slot))))
(defthm ph-t-map-p
  (equal (h-t-map-p (ph-clear st)) (h-t-map-p st))
  :hints (("Goal" :in-theory (enable h-t-map-p))))
(defthm ph-t-selection-error
  (equal (h-t-selection-error (ph-clear st) obs)
         (h-t-selection-error st obs))
  :hints (("Goal" :in-theory (enable h-t-selection-error))))
(defthm ph-t-live
  (equal (h-t-live (ph-clear st) obs now)
         (h-t-live st obs now))
  :hints (("Goal" :in-theory (enable h-t-live))))
(defthm ph-t-profile
  (equal (h-t-profile (ph-clear st) obs)
         (h-t-profile st obs))
  :hints (("Goal" :in-theory (enable h-t-profile))))
(defthm ph-t-session-key
  (equal (h-t-session-key (ph-clear st) sid)
         (h-t-session-key st sid))
  :hints (("Goal" :in-theory (enable h-t-session-key))))
(defthm ph-t-open-key
  (equal (h-t-open-key (ph-clear st) obs wire)
         (h-t-open-key st obs wire))
  :hints (("Goal" :in-theory (enable h-t-open-key))))
(defthm ph-read
  (equal (h-read (ph-clear st) wire now obs)
         (h-read st wire now obs))
  :hints (("Goal" :in-theory (enable h-read))))
(defthm ph-t-response-header
  (equal (h-t-response-header (ph-clear st) req obs)
         (h-t-response-header st req obs))
  :hints (("Goal" :in-theory (enable h-t-response-header))))
(defthm ph-t-response-key
  (equal (h-t-response-key (ph-clear st) req obs)
         (h-t-response-key st req obs))
  :hints (("Goal" :in-theory (enable h-t-response-key))))
(defthm ph-t-response-inner
  (equal (h-t-response-inner (ph-clear st) header nonce now data-text)
         (h-t-response-inner st header nonce now data-text))
  :hints (("Goal" :in-theory (enable h-t-response-inner))))
(defthm ph-t-transmitted-p
  (equal (h-t-transmitted-p (ph-clear st) req wire inner now data-text)
         (h-t-transmitted-p st req wire inner now data-text))
  :hints (("Goal" :in-theory (enable h-t-transmitted-p))))
(defthm ph-send
  (equal (h-send (ph-clear st) req now obs data-text)
         (h-send st req now obs data-text))
  :hints (("Goal" :in-theory (enable h-send))))
(defthm ph-fresh-offer
  (equal (h-fresh-offer (ph-clear st) p)
         (h-fresh-offer st p))
  :hints (("Goal" :in-theory (enable h-fresh-offer))))
(defthm ph-first-ok
  (equal (h-first-ok (ph-clear st) req p)
         (h-first-ok st req p))
  :hints (("Goal" :in-theory (enable h-first-ok))))
(defthm ph-run-data
  (equal (h-run-data (ph-clear st) req now p)
         (h-run-data st req now p))
  :hints (("Goal" :in-theory (enable h-run-data))))
(defthm ph-new-run
  (equal (h-new-run (ph-clear st) req now p ledger)
         (h-new-run st req now p ledger))
  :hints (("Goal" :in-theory (enable h-new-run))))
(defthm ph-start
  (equal (h-start (ph-clear st) req now obs)
         (h-start st req now obs))
  :hints (("Goal" :in-theory (enable h-start))))
(defthm ph-admission-p
  (equal (h-admission-p (ph-clear st) req now obs run key)
         (h-admission-p st req now obs run key))
  :hints (("Goal" :in-theory (enable h-admission-p))))
(defthm ph-session
  (equal (h-session (ph-clear st) req now run key)
         (h-session st req now run key))
  :hints (("Goal" :in-theory (enable h-session))))
(defthm ph-admission
  (equal (h-admission (ph-clear st) req now obs run key ledger terminal pdata)
         (h-admission st req now obs run key ledger terminal pdata))
  :hints (("Goal" :in-theory (enable h-admission))))
(defthm ph-ke3
  (equal (h-ke3 (ph-clear st) req now obs)
         (h-ke3 st req now obs))
  :hints (("Goal" :in-theory (enable h-ke3))))
(defthm ph-live-ceremony
  (equal (h-live-ceremony (ph-clear st) now run p)
         (h-live-ceremony st now run p))
  :hints (("Goal" :in-theory (enable h-live-ceremony))))
(defthm ph-assertion-ok
  (equal (h-assertion-ok (ph-clear st) req p a)
         (h-assertion-ok st req p a))
  :hints (("Goal" :in-theory (enable h-assertion-ok))))
(defthm ph-fido-key
  (equal (h-fido-key (ph-clear st) req run p a)
         (h-fido-key st req run p a))
  :hints (("Goal" :in-theory (enable h-fido-key))))
(defthm ph-assertion
  (equal (h-assertion (ph-clear st) req now obs)
         (h-assertion st req now obs))
  :hints (("Goal" :in-theory (enable h-assertion))))
(defthm ph-install-authority
  (equal (h-install-authority (ph-clear st) req now)
         (h-install-authority st req now))
  :hints (("Goal" :in-theory (enable h-install-authority))))
(defthm ph-validated
  (equal (h-validated (ph-clear st) req p)
         (h-validated st req p))
  :hints (("Goal" :in-theory (enable h-validated))))
(defthm ph-installation
  (equal (h-installation (ph-clear st) req now obs)
         (h-installation st req now obs))
  :hints (("Goal" :in-theory (enable h-installation))))
(defthm ph-sign
  (equal (h-sign (ph-clear st) req now obs)
         (h-sign st req now obs))
  :hints (("Goal" :in-theory (enable h-sign))))
(defthm ph-expire
  (equal (h-expire (ph-clear st) req now)
         (ph-clear (h-expire st req now)))
  :hints (("Goal" :in-theory (enable h-expire))))
(defthm ph-exchange
  (equal (h-exchange (ph-clear st) req now obs)
         (h-exchange st req now obs))
  :hints (("Goal" :in-theory (enable h-exchange))))
(defthm ph-allowed
  (equal (h-allowed (ph-clear st) req obs)
         (h-allowed st req obs))
  :hints (("Goal" :in-theory (enable h-allowed))))
(defthm ph-decide
  (equal (h-decide (ph-clear st) req now obs expected)
         (h-decide st req now obs expected))
  :hints (("Goal" :in-theory (enable h-decide))))
(defthm ph-reply-schema
  (equal (h-reply-schema (ph-clear st) req body)
         (h-reply-schema st req body))
  :hints (("Goal" :in-theory (enable h-reply-schema))))
(defthm ph-reply
  (equal (h-reply (ph-clear st) req now obs plan)
         (h-reply st req now obs plan))
  :hints (("Goal" :in-theory (enable h-reply))))
(defthm ph-stage
  (equal (h-stage (ph-clear st) req now)
         (ph-clear (h-stage st req now)))
  :hints (("Goal" :in-theory (enable h-stage))))
