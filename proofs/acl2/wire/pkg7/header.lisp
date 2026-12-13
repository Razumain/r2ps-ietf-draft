;; Combine the wire layers without normalizing the bytes used by JOSE.
(in-package "ACL2")
(include-book "jwe-hash")
(include-book "../pkg6/receive")

;; Return the exact transmitted parts alongside the received header.
;; This checks framing and JSON object shape, not individual JOSE fields.
(defund r2ps-open-compact (kind wire)
  (declare (xargs :guard t))
  (let ((parts (r2ps-compact-parse kind wire)))
    (and (consp parts) (character-listp (car parts))
         (mv-let (ok bytes) (r2ps-base64url-decode (str::implode (car parts)))
           (and ok
                (let ((obj (r2ps-read-jose-header bytes)))
                  (and obj (cons obj parts))))))))

(defthm r2ps-open-compact-original
  (implies (r2ps-open-compact kind wire)
           (equal (r2ps-compact-join (cdr (r2ps-open-compact kind wire))) wire))
  :hints (("Goal" :use (r2ps-compact-parse-sound)
           :in-theory (e/d (r2ps-open-compact)
                           (r2ps-compact-join r2ps-base64url-decode))))
  :rule-classes nil)

(defthm r2ps-open-compact-header
  (let* ((result (r2ps-open-compact kind wire))
         (header (car result))
         (raw (str::implode (cadr result)))
         (decoded (mv-nth 1 (r2ps-base64url-decode raw))))
    (implies result
             (and (equal (car header) :object)
                  (equal header (r2ps-read-json decoded))
                  (r2ps-utf8-stringp decoded)
                  (no-duplicatesp-equal (strip-cars (cadr header))))))
  :hints (("Goal"
           :use ((:instance r2ps-read-json-success
                            (text (mv-nth 1 (r2ps-base64url-decode
                                            (str::implode (car (r2ps-compact-parse kind wire))))))))
           :in-theory (e/d (r2ps-open-compact r2ps-read-jose-header)
                           (r2ps-base64url-decode))))
  :rule-classes nil)
