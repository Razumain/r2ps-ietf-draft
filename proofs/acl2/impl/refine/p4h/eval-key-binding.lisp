;; Key identities come from the trusted OPAQUE provider. The handler
;; carries opaque protocol bytes and generation labels. KEY-OWNERS is a
;; ghost projection of the provider's allocation, keyed by stable key
;; identity, with context, slot, and generation as values. It adds no field
;; to a request, provider receipt, or handler state.
(in-package "ACL2")
(include-book "eval-offer")

(local
 (defthm p4he-row-generation-present
   (implies (and (alistp rows) (h-get slot rows)
                 (equal gen (h-get :gen (h-get slot rows))))
            (h-generation-in-use gen rows))
   :hints (("Goal" :induct (h-generation-in-use gen rows)
            :in-theory (enable h-get h-map)))))

(defthm p4he-offer-key-separation
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (installed (h-row :slots slot st))
         (run (h-pending (h-get :post row) req))
         (context (h-get :ctx st)))
    (implies (and (r-real row) (eq (p4he-kind row) :next-generation)
                  (alistp (h-get :slots st)) installed
                  (equal (h-get offer-key key-owners)
                         (list context (h-current-id req) (h-get :new-gen run)))
                  (equal (h-get installed-key key-owners)
                         (list context slot (h-get :gen installed))))
             (not (equal offer-key installed-key))))
  :hints (("Goal" :use (p4he-next-generation-offer
                         (:instance p4he-row-generation-present
                                    (rows (h-get :slots (h-get :before row)))
                                    (gen (h-get :new-gen
                                                (h-pending (h-get :post row)
                                                           (h-get :req row))))))
           :in-theory (enable h-row)))
  :rule-classes nil)

;; Wide runtime coverage requires C5 to give the actual invoked key and
;; actual output provenance, including this offer's call and every
;; installed key in the relevant logical server state. Equality of key
;; identities is symbolic. Cryptographic key independence requires the
;; provider's key-generation or domain-separation contract separately.

;; A provider supplies the actual evaluated key's owner according to
;; the generation argument of its invocation. A particular installed
;; key identity is supplied by the same allocation, independently of
;; the charge observation. If the identities agree, the next-generation
;; branch is impossible and the charge is to that installed slot.
(defthm p4he-evaluation-under-installed-key
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (installed (h-row :slots slot st))
         (run (h-pending (h-get :post row) req))
         (gen (if (eq (p4he-kind row) :installed)
                  (h-get :gen (h-active-slot st req))
                (h-get :new-gen run)))
         (context (h-get :ctx st)))
    (implies (and (r-real row) (p4he-kind row)
                  (alistp (h-get :slots st)) installed
                  (equal evaluated-key installed-key)
                  (equal (h-get evaluated-key key-owners)
                         (list context (h-current-id req) gen))
                  (equal (h-get installed-key key-owners)
                         (list context slot (h-get :gen installed))))
             (and (eq (p4he-kind row) :installed)
                  (rc-payment row)
                  (equal (h-get :slot run) slot)
                  (equal (h-get :gen run) (h-get :gen installed)))))
  :hints (("Goal" :use (p4he-installed-paid
                         (:instance p4he-offer-key-separation (offer-key evaluated-key)))
           :in-theory (enable p4he-kind)))
  :rule-classes nil)
