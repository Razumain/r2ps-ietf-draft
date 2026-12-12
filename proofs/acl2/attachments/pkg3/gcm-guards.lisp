(in-package "ACL2")

(include-book "gcm-proofs")
(local (include-book "kestrel/lists-light/append" :dir :system))

(local
 (defthm bv-arrayp-of-unpackbv-for-gcm
   (implies (and (natp count) (natp width))
            (bv-arrayp width count (unpackbv count width block)))
   :hints (("Goal" :in-theory (enable bv-arrayp)))))

(local
 (defthm integer-listp-of-aes-copy-state-to-array
   (implies (aes::statep state)
            (integer-listp (aes::copy-state-to-array state)))
   :hints (("Goal" :in-theory (enable aes::copy-state-to-array)))))

(verify-guards aes256-gcm-block)

(verify-guards gcm-gf128-mul-step)
(verify-guards gcm-gf128-mul)

(local
 (defthm unsigned-byte-p-128-of-gcm-gf128-mul-step
   (implies (unsigned-byte-p 128 z)
            (unsigned-byte-p 128 (gcm-gf128-mul-step bits x v z)))
   :hints (("Goal" :induct (gcm-gf128-mul-step bits x v z)
            :in-theory (enable gcm-gf128-mul-step)))))

(local
 (defthm unsigned-byte-p-128-of-gcm-gf128-mul
   (unsigned-byte-p 128 (gcm-gf128-mul x y))
   :hints (("Goal" :in-theory (enable gcm-gf128-mul)))))

(verify-guards gcm-ghash-update)

(local
 (defthm unsigned-byte-p-128-of-gcm-ghash-update
   (implies (unsigned-byte-p 128 y)
            (unsigned-byte-p 128 (gcm-ghash-update h y octets)))
   :hints (("Goal" :induct (gcm-ghash-update h y octets)
            :in-theory (enable gcm-ghash-update)))))

(verify-guards gcm-ghash)
(verify-guards gcm-j0)
(verify-guards gcm-inc32)

(local
 (defthm unsigned-byte-p-128-of-gcm-ghash
   (unsigned-byte-p 128 (gcm-ghash h aad ciphertext))
   :hints (("Goal" :in-theory (enable gcm-ghash)))))

(local
 (defthm unsigned-byte-p-128-of-gcm-j0
   (unsigned-byte-p 128 (gcm-j0 h iv))
   :hints (("Goal" :in-theory (enable gcm-j0)))))

(local
 (defthm unsigned-byte-p-128-of-gcm-inc32
   (unsigned-byte-p 128 (gcm-inc32 counter))
   :hints (("Goal" :in-theory (enable gcm-inc32)))))

(verify-guards gcm-gctr-stream)
(verify-guards gcm-xor-octets)

(local
 (defthm len-of-gcm-gctr-stream
   (equal (len (gcm-gctr-stream key counter remaining)) (nfix remaining))
   :hints (("Goal" :induct (gcm-gctr-stream key counter remaining)
            :in-theory (enable gcm-gctr-stream)))))

(local
 (defthm unsigned-byte-listp-of-gcm-gctr-stream
   (unsigned-byte-listp 8 (gcm-gctr-stream key counter remaining))
   :hints (("Goal" :induct (gcm-gctr-stream key counter remaining)
            :in-theory (enable gcm-gctr-stream)))))

(verify-guards gcm-gctr)
(verify-guards aes256-gcm-input-p)
(verify-guards aes256-gcm-context)
(verify-guards gcm-tag)

(verify-guards aes256-gcm-expected-tag
  :hints (("Goal" :in-theory (enable aes256-gcm-input-p aes256-gcm-context))))

(verify-guards aes256-gcm-encrypt
  :hints (("Goal" :in-theory (enable aes256-gcm-input-p aes256-gcm-context))))

(verify-guards aes256-gcm-decrypt
  :hints (("Goal" :in-theory (enable aes256-gcm-input-p aes256-gcm-context))))
