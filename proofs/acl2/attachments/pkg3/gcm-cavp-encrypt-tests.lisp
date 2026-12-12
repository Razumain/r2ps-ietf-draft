(in-package "ACL2")

(include-book "gcm-test-support")

; NIST CAVP GCM vectors, CAVS 14.0, generated 2012-08-31.
; https://csrc.nist.gov/CSRC/media/Projects/Cryptographic-Algorithm-Validation-Program/documents/mac/gcmtestvectors.zip
; Archive SHA-256: f9fc479e134cde2980b3bb7cddbcb567b2cd96fd753835243ed067699f26a023
; Keylen=256, IVlen=96, Taglen=128. The case comments give bit lengths.

; gcmEncryptExtIV256.rsp, Count=0 for each plaintext/AAD length pair.

; PTlen=0, AADlen=0, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "b52c505a37d78eda5dd34f20c22540ea1b58963cf8e5bf8ffa85f9f2492505b4"
    "516c33929df5a3284ff463d7"
    ""
    ""
    ""
    "bdc1ac884d332457a1d2664f168c76f0"))

; PTlen=0, AADlen=128, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "78dc4e0aaf52d935c3c01eea57428f00ca1fd475f5da86a49c8dd73d68c8e223"
    "d79cf22d504cc793c3fb6c8a"
    "b96baa8c1c75a671bfb2d08d06be5f36"
    ""
    ""
    "3e5d486aa2e30b22e040b85723a06e76"))

; PTlen=0, AADlen=160, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "886cff5f3e6b8d0e1ad0a38fcdb26de97e8acbe79f6bed66959a598fa5047d65"
    "3a8efa1cd74bbab5448f9945"
    "519fee519d25c7a304d6c6aa1897ee1eb8c59655"
    ""
    ""
    "f6d47505ec96c98a42dc3ae719877b87"))

; PTlen=0, AADlen=384, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "f4069bb739d07d0cafdcbc609ca01597f985c43db63bbaaa0debbb04d384e49c"
    "d25ff30fdc3d464fe173e805"
    (concatenate 'string
      "3e1449c4837f0892f9d55127c75c4b25d69be334baf5f19394d2d8bb460cbf2120e14736d0f634aa"
      "792feca20e455f11")
    ""
    ""
    "805ec2931c2181e5bfb74fa0a975f0cf"))

; PTlen=0, AADlen=720, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "03ccb7dbc7b8425465c2c3fc39ed0593929ffd02a45ff583bd89b79c6f646fe9"
    "fd119985533bd5520b301d12"
    (concatenate 'string
      "98e68c10bf4b5ae62d434928fc6405147c6301417303ef3a703dcfd2c0c339a4d0a89bd29fe61fec"
      "f1066ab06d7a5c31a48ffbfed22f749b17e9bd0dc1c6f8fbd6fd4587184db964d5456132106d7823"
      "38c3f117ec05229b0899")
    ""
    ""
    "cf54e7141349b66f248154427810c87a"))

; PTlen=128, AADlen=0, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "31bdadd96698c204aa9ce1448ea94ae1fb4a9a0b3c9d773b51bb1822666b8f22"
    "0d18e06c7c725ac9e362e1ce"
    ""
    "2db5168e932556f8089a0622981d017d"
    "fa4362189661d163fcd6a56d8bf0405a"
    "d636ac1bbedd5cc3ee727dc2ab4a9489"))

; PTlen=128, AADlen=128, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "92e11dcdaa866f5ce790fd24501f92509aacf4cb8b1339d50c9c1240935dd08b"
    "ac93a1a6145299bde902f21a"
    "1e0889016f67601c8ebea4943bc23ad6"
    "2d71bcfa914e4ac045b2aa60955fad24"
    "8995ae2e6df3dbf96fac7b7137bae67f"
    "eca5aa77d51d4a0a14d9c51e1da474ab"))

; PTlen=128, AADlen=160, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "83688deb4af8007f9b713b47cfa6c73e35ea7a3aa4ecdb414dded03bf7a0fd3a"
    "0b459724904e010a46901cf3"
    "794a14ccd178c8ebfd1379dc704c5e208f9d8424"
    "33d893a2114ce06fc15d55e454cf90c3"
    "cc66bee423e3fcd4c0865715e9586696"
    "0fb291bd3dba94a1dfd8b286cfb97ac5"))

; PTlen=128, AADlen=384, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "e4fed339c7b0cd267305d11ab0d5c3273632e8872d35bdc367a1363438239a35"
    "0365882cf75432cfd23cbd42"
    (concatenate 'string
      "8a97d2af5d41160ac2ff7dd8ba098e7aa4d618f0f455957d6a6d0801796747ba57c32dfbaaaf1517"
      "6528fe3a0e4550c9")
    "fff39a087de39a03919fbd2f2fa5f513"
    "8d9e68f03f7e5f4a0ffaa7650d026d08"
    "3554542c478c0635285a61d1b51f6afa"))

; PTlen=128, AADlen=720, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "80d755e24d129e68a5259ec2cf618e39317074a83c8961d3768ceb2ed8d5c3d7"
    "7598c07ba7b16cd12cf50813"
    (concatenate 'string
      "0e94f4c48fd0c9690c853ad2a5e197c5de262137b69ed0cdfa28d8d12413e4ffff15374e1cccb042"
      "3e8ed829a954a335ed705a272ad7f9abd1057c849bb0d54b768e9d79879ec552461cc04adb6ca004"
      "0c5dd5bc733d21a93702")
    "5e7fd1298c4f15aa0f1c1e47217aa7a9"
    "5762a38cf3f2fdf3645d2f6696a7eead"
    "8a6708e69468915c5367573924fe1ae3"))

; PTlen=104, AADlen=0, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "82c4f12eeec3b2d3d157b0f992d292b237478d2cecc1d5f161389b97f999057a"
    "7b40b20f5f397177990ef2d1"
    ""
    "982a296ee1cd7086afad976945"
    "ec8e05a0471d6b43a59ca5335f"
    "113ddeafc62373cac2f5951bb9165249"))

; PTlen=104, AADlen=128, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "dad89d9be9bba138cdcf8752c45b579d7e27c3dbb40f53e771dd8cfd500aa2d5"
    "cfb2aec82cfa6c7d89ee72ff"
    "6e43784a91851a77667a02198e28dc32"
    "b526ba1050177d05b0f72f8d67"
    "8b29e66e924ecae84f6d8f7d68"
    "1e365805c8f28b2ed8a5cadfd9079158"))

; PTlen=104, AADlen=160, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "69b458f2644af9020463b40ee503cdf083d693815e2659051ae0d039e606a970"
    "8d1da8ab5f91ccd09205944b"
    "036ad5e5494ef817a8af2f5828784a4bfedd1653"
    "f3e0e09224256bf21a83a5de8d"
    "c0a62d77e6031bfdc6b13ae217"
    "a794a9aaee48cd92e47761bf1baff0af"))

; PTlen=104, AADlen=384, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "5f671466378f470ba5f5160e2209f3d95a48b7e560625d5a08654414de23aee2"
    "6b3c08a663d04132243dd96c"
    (concatenate 'string
      "12965559c31d538f937bda6eee9c93b0387318dc5d9496fb1c3a0b9b978dbfebff2a5823974ee9d6"
      "79834dbe59f7ec51")
    "c428592d9f8a7f107ec4d0df05"
    "1d8d7fe4357080c817303ce19c"
    "e88d6b566fdc7b4fd62106bd2eb806ec"))

; PTlen=104, AADlen=720, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "ff9506b4d46ba54128876fadfcc673a4c927c618ea7d95cfcaa508cbc8f7fc66"
    "3742ad2208a0484345eee1be"
    (concatenate 'string
      "f1360a27fdc244be8739d85af6491c762a693aafe668c449515fdeeedb6a90aeee3891bbc8b69adc"
      "6a6426cb12fcdebc32c9f58c5259d128b91efa28620a3a9a0168b0ff5e76951cb41647ba4aa1f87f"
      "ac0d97ac580e42cffc7e")
    "7fd0d6cadc92cad27bb2d7d8c8"
    "bdb8346b28eb4d7226493611a6"
    "7484d827b767647f44c7f94a39f8175c"))

; PTlen=256, AADlen=0, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "268ed1b5d7c9c7304f9cae5fc437b4cd3aebe2ec65f0d85c3918d3d3b5bba89b"
    "9ed9d8180564e0e945f5e5d4"
    ""
    "fe29a40d8ebf57262bdb87191d01843f4ca4b2de97d88273154a0b7d9e2fdb80"
    "791a4a026f16f3a5ea06274bf02baab469860abde5e645f3dd473a5acddeecfc"
    "05b2b74db0662550435ef1900e136b15"))

; PTlen=256, AADlen=128, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "37ccdba1d929d6436c16bba5b5ff34deec88ed7df3d15d0f4ddf80c0c731ee1f"
    "5c1b21c8998ed6299006d3f9"
    "22ed235946235a85a45bc5fad7140bfa"
    "ad4260e3cdc76bcc10c7b2c06b80b3be948258e5ef20c508a81f51e96a518388"
    "3b335f8b08d33ccdcad228a74700f1007542a4d1e7fc1ebe3f447fe71af29816"
    "1fbf49cc46f458bf6e88f6370975e6d4"))

; PTlen=256, AADlen=160, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "5853c020946b35f2c58ec427152b840420c40029636adcbb027471378cfdde0f"
    "eec313dd07cc1b3e6b068a47"
    "1389b522c24a774181700553f0246bbabdd38d6f"
    "ce7458e56aef9061cb0c42ec2315565e6168f5a6249ffd31610b6d17ab64935e"
    "eadc3b8766a77ded1a58cb727eca2a9790496c298654cda78febf0da16b6903b"
    "3d49a5b32fde7eafcce90079217ffb57"))

; PTlen=256, AADlen=384, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "dc776f0156c15d032623854b625c61868e5db84b7b6f9fbd3672f12f0025e0f6"
    "67130951c4a57f6ae7f13241"
    (concatenate 'string
      "fd0920faeb7b212932280a009bac969145e5c316cf3922622c3705c3457c4e9f124b2076994323fb"
      "cfb523f8ed16d241")
    "9378a727a5119595ad631b12a5a6bc8a91756ef09c8d6eaa2b718fe86876da20"
    "6d958c20870d401a3c1f7a0ac092c97774d451c09f7aae992a8841ff0ab9d60d"
    "b876831b4ecd7242963b040aa45c4114"))

; PTlen=256, AADlen=720, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "26bf255bee60ef0f653769e7034db95b8c791752754e575c761059e9ee8dcf78"
    "cecd97ab07ce57c1612744f5"
    (concatenate 'string
      "afebbe9f260f8c118e52b84d8880a34622675faef334cdb41be9385b7d059b79c0f8a432d25f8b71"
      "e781b177fce4d4c57ac5734543e85d7513f96382ff4b2d4b95b2f1fdbaf9e78bbd1db13a7dd26e8a"
      "4ac83a3e8ab42d1d545f")
    "96983917a036650763aca2b4e927d95ffc74339519ed40c4336dba91edfbf9ad"
    "e34b1540a769f7913331d66796e00bdc3ee0f258cf244eb7663375cc5ad6c658"
    "3841f02beb7a7fca7e578922d0a2f80c"))

; PTlen=408, AADlen=0, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "1fded32d5999de4a76e0f8082108823aef60417e1896cf4218a2fa90f632ec8a"
    "1f3afa4711e9474f32e70462"
    ""
    (concatenate 'string
      "06b2c75853df9aeb17befd33cea81c630b0fc53667ff45199c629c8e15dce41e530aa792f796b813"
      "8eeab2e86c7b7bee1d40b0")
    (concatenate 'string
      "91fbd061ddc5a7fcc9513fcdfdc9c3a7c5d4d64cedf6a9c24ab8a77c36eefbf1c5dc00bc50121b96"
      "456c8cd8b6ff1f8b3e480f")
    "30096d340f3d5c42d82a6f475def23eb"))

; PTlen=408, AADlen=128, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "5fe01c4baf01cbe07796d5aaef6ec1f45193a98a223594ae4f0ef4952e82e330"
    "bd587321566c7f1a5dd8652d"
    "9013617817dda947e135ee6dd3653382"
    (concatenate 'string
      "881dc6c7a5d4509f3c4bd2daab08f165ddc204489aa8134562a4eac3d0bcad7965847b102733bb63"
      "d1e5c598ece0c3e5dadddd")
    (concatenate 'string
      "16e375b4973b339d3f746c1c5a568bc7526e909ddff1e19c95c94a6ccff210c9a4a40679de5760c3"
      "96ac0e2ceb1234f9f5fe26")
    "abd3d26d65a6275f7a4f56b422acab49"))

; PTlen=408, AADlen=160, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "24501ad384e473963d476edcfe08205237acfd49b5b8f33857f8114e863fec7f"
    "9ff18563b978ec281b3f2794"
    "adb5ec720ccf9898500028bf34afccbcaca126ef"
    (concatenate 'string
      "27f348f9cdc0c5bd5e66b1ccb63ad920ff2219d14e8d631b3872265cf117ee86757accb158bd9abb"
      "3868fdc0d0b074b5f01b2c")
    (concatenate 'string
      "eb7cb754c824e8d96f7c6d9b76c7d26fb874ffbf1d65c6f64a698d839b0b06145dae82057ad55994"
      "cf59ad7f67c0fa5e85fab8")
    "bc95c532fecc594c36d1550286a7a3f0"))

; PTlen=408, AADlen=384, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "463b412911767d57a0b33969e674ffe7845d313b88c6fe312f3d724be68e1fca"
    "611ce6f9a6880750de7da6cb"
    (concatenate 'string
      "0a682fbc6192e1b47a5e0868787ffdafe5a50cead3575849990cdd2ea9b3597749403efb4a56684f"
      "0c6bde352d4aeec5")
    (concatenate 'string
      "e7d1dcf668e2876861940e012fe52a98dacbd78ab63c08842cc9801ea581682ad54af0c34d0d7f6f"
      "59e8ee0bf4900e0fd85042")
    (concatenate 'string
      "8886e196010cb3849d9c1a182abe1eeab0a5f3ca423c3669a4a8703c0f146e8e956fb122e0d721b8"
      "69d2b6fcd4216d7d4d3758")
    "2469cecd70fd98fec9264f71df1aee9a"))

; PTlen=408, AADlen=720, Count=0.
(assert-event
  (check-gcm-vector :round-trip
    "148579a3cbca86d5520d66c0ec71ca5f7e41ba78e56dc6eebd566fed547fe691"
    "b08a5ea1927499c6ecbfd4e0"
    (concatenate 'string
      "e4f963f015ffbb99ee3349bbaf7e8e8e6c2a71c230a48f9d59860a29091d2747e01a5ca572347e24"
      "7d25f56ba7ae8e05cde2be3c97931292c02370208ecd097ef692687fecf2f419d3200162a6480a57"
      "dad408a0dfeb492e2c5d")
    (concatenate 'string
      "9d0b15fdf1bd595f91f8b3abc0f7dec927dfd4799935a1795d9ce00c9b879434420fe42c275a7cd7"
      "b39d638fb81ca52b49dc41")
    (concatenate 'string
      "2097e372950a5e9383c675e89eea1c314f999159f5611344b298cda45e62843716f215f82ee66391"
      "9c64002a5c198d7878fd3f")
    "adbecdb0d5c2224d804d2886ff9a5760"))

; Derived from PTlen=104, AADlen=160, Count=0 by flipping the low bit of the first AAD octet.
(assert-event
  (check-gcm-vector :reject
    "69b458f2644af9020463b40ee503cdf083d693815e2659051ae0d039e606a970"
    "8d1da8ab5f91ccd09205944b"
    "026ad5e5494ef817a8af2f5828784a4bfedd1653"
    "f3e0e09224256bf21a83a5de8d"
    "c0a62d77e6031bfdc6b13ae217"
    "a794a9aaee48cd92e47761bf1baff0af"))

; Derived from PTlen=104, AADlen=160, Count=0 by appending one zero octet to AAD.
(assert-event
  (check-gcm-vector :reject
    "69b458f2644af9020463b40ee503cdf083d693815e2659051ae0d039e606a970"
    "8d1da8ab5f91ccd09205944b"
    "036ad5e5494ef817a8af2f5828784a4bfedd165300"
    "f3e0e09224256bf21a83a5de8d"
    "c0a62d77e6031bfdc6b13ae217"
    "a794a9aaee48cd92e47761bf1baff0af"))
