(in-package "ACL2")

(include-book "gcm-test-support")

; NIST CAVP GCM vectors, CAVS 14.0, generated 2012-08-31.
; https://csrc.nist.gov/CSRC/media/Projects/Cryptographic-Algorithm-Validation-Program/documents/mac/gcmtestvectors.zip
; Archive SHA-256: f9fc479e134cde2980b3bb7cddbcb567b2cd96fd753835243ed067699f26a023
; Keylen=256, IVlen=96, Taglen=128. The case comments give bit lengths.

; gcmDecrypt256.rsp, first PASS and first FAIL per plaintext/AAD length pair.

; PTlen=0, AADlen=0, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "f5a2b27c74355872eb3ef6c5feafaa740e6ae990d9d48c3bd9bb8235e589f010"
    "58d2240f580a31c1d24948e9"
    ""
    ""
    ""
    "15e051a5e4a5f5da6cea92e2ebee5bac"))

; PTlen=0, AADlen=0, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "e5a8123f2e2e007d4e379ba114a2fb66e6613f57c72d4e4f024964053028a831"
    "51e43385bf533e168427e1ad"
    ""
    ""
    ""
    "38fe845c66e66bdd884c2aecafd280e6"))

; PTlen=0, AADlen=128, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "6dfdafd6703c285c01f14fd10a6012862b2af950d4733abb403b2e745b26945d"
    "3749d0b3d5bacb71be06ade6"
    "c0d249871992e70302ae008193d1e89f"
    ""
    ""
    "4aa4cc69f84ee6ac16d9bfb4e05de500"))

; PTlen=0, AADlen=128, Count=4, FAIL.
(assert-event
  (check-gcm-vector :reject
    "2c392a5eb1a9c705371beda3a901c7c61dca4d93b4291de1dd0dd15ec11ffc45"
    "0723fb84a08f4ea09841f32a"
    "140be561b6171eab942c486a94d33d43"
    ""
    ""
    "aa0e1c9b57975bfc91aa137231977d2c"))

; PTlen=0, AADlen=160, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "c0b46dc989a7bd45c15553e86a0bf206bf85a5222df1d5a7c8620ec8fa94cb95"
    "c140cffdba21d9226eca8284"
    "410a4afa61dd30c2d687ba9cba18fe8a0cd37d58"
    ""
    ""
    "54ba2bc9b8621d84e936c839c0de7118"))

; PTlen=0, AADlen=160, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "d33c33b003bda4bc2ae47b4f5e477e90607a6342967a73d8a88151ee99394b1a"
    "cfc54a48b843763db1cdbaf6"
    "840befba8ef6ad83a74934919195a70f2d891dc0"
    ""
    ""
    "9dde8b668c585f513f3048b8a2cd1b06"))

; PTlen=0, AADlen=384, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "8a7425bf862b2ea030c3c365a04a2d5bb537f317f091766743effc628d81bbf5"
    "d48dbe98ce2548c0e7bcd1e5"
    (concatenate 'string
      "bb8c00e42e217118c9b86deb3663943cad0b256a40f74dfb3af36ea040b4ccaaadb507604dfd0e21"
      "4419b9b394802d9b")
    ""
    ""
    "9f83a8fd4146dc53909ddc4c09f50ba8"))

; PTlen=0, AADlen=384, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "752a9b3cc5f29bba64e773460c7396c13f911fe77de054097da5b682ea525d79"
    "f93e50fe23883216de85d3b4"
    (concatenate 'string
      "346dd8f25abaf85221fcbbccf794fe3c6794c0f16557e2ba14f9c03bffc99ee5539b9142d1952e66"
      "af35df91250e690b")
    ""
    ""
    "f02936676e36e7598258c37210b4470f"))

; PTlen=0, AADlen=720, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "a4851117328a93bf528382f22f35ac94688259fd2f517e4fd27ee9cf9b8c8a2c"
    "44395ca4943aca24875a281a"
    (concatenate 'string
      "b9a63c85bd7cb93c9d2543572099ac0a0b1ab4dddbea4c75bacfab9755ae763cb1062a594dda9ca8"
      "60134c74776752ad357cfda32d1c20e896370dac5808c147061ed1545a2a6ff26fe2e0e2e38ec887"
      "c1e210cecad4a8c9a86d")
    ""
    ""
    "1b13e6132415fd70d9092e32ff2759be"))

; PTlen=0, AADlen=720, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "eb49e7065fd7f9b49d198b43d40653a20656fc44b304a716f4c5f9fb586ef073"
    "1301a9d18481ba7841d9ccce"
    (concatenate 'string
      "71693a9e655ea0dc084a7bc9ae91a98743adcd77fa9185bd0adcb4c18e67ff752b6a476e8100bded"
      "46c7ac2327cf3e804cda520e535bc62ffe19f5f46b866d70cf99e8ce3dbbfd9f40c755859b48bdf2"
      "d967a501a58f1c739974")
    ""
    ""
    "5be6d5030b8afb923e3f8ef2767f4e93"))

; PTlen=128, AADlen=0, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "4c8ebfe1444ec1b2d503c6986659af2c94fafe945f72c1e8486a5acfedb8a0f8"
    "473360e0ad24889959858995"
    ""
    "7789b41cb3ee548814ca0b388c10b343"
    "d2c78110ac7e8f107c0df0570bd7c90c"
    "c26a379b6d98ef2852ead8ce83a833a7"))

; PTlen=128, AADlen=0, Count=2, FAIL.
(assert-event
  (check-gcm-vector :reject
    "c997768e2d14e3d38259667a6649079de77beb4543589771e5068e6cd7cd0b14"
    "835090aed9552dbdd45277e2"
    ""
    ""
    "9f6607d68e22ccf21928db0986be126e"
    "f32617f67c574fd9f44ef76ff880ab9f"))

; PTlen=128, AADlen=128, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "54e352ea1d84bfe64a1011096111fbe7668ad2203d902a01458c3bbd85bfce14"
    "df7c3bca00396d0c018495d9"
    "7e968d71b50c1f11fd001f3fef49d045"
    "85fc3dfad9b5a8d3258e4fc44571bd3b"
    "426e0efc693b7be1f3018db7ddbb7e4d"
    "ee8257795be6a1164d7e1d2d6cac77a7"))

; PTlen=128, AADlen=128, Count=2, FAIL.
(assert-event
  (check-gcm-vector :reject
    "9a0343f850a6427120f764789ffec6d237447b898fbf51d2182f065d3861497d"
    "3deef6f453dd70d92143adcd"
    "dbb8226a624520863db6897017b2a4f8"
    ""
    "e93165935ac18e3a2845d15fe31a9286"
    "f5fc50d18766bc3d9e16dd136d45816b"))

; PTlen=128, AADlen=160, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "aef220035cbb9e47ce605698aa28e3b0ba50b4ffcd473bb8da2017889b38055f"
    "cde7af095360ea827778761d"
    "f269837306abbcee2da1722f28be35163e3d8567"
    "9775db638e5d964fc9c70b5fe456ec14"
    "bb1cdf25717445e5a77444d488387aee"
    "e72340deabc1589125e9e4a2755512c7"))

; PTlen=128, AADlen=160, Count=4, FAIL.
(assert-event
  (check-gcm-vector :reject
    "041ef9cd359ac65b7937dcee46778d19dc32a312c81edc15dbc8918df75081f0"
    "4bf5a7c50201a6586b1dcdb5"
    "10980f54fdbd18e49a48cf74ecbbb7e9d22083a3"
    ""
    "2c24ef09b6a01b5f200c59284316fa56"
    "36c2da827d58cdc8cd3faf0a335b1846"))

; PTlen=128, AADlen=384, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "16ac8e71760c1fd4eba37422bcbcaaf67513fe6822d00a14e3ab62a6ca559931"
    "7021d16596de09585b50673a"
    (concatenate 'string
      "ecdca487c04e574ff11acec743c66e052e80bbc7fe67273246e218e8c82de0e691dcf4945572a219"
      "5b57c2257d2c8f41")
    "5ddecdab11e715d0b5996d46cb18715a"
    "073988485ae13dddb025f7f07059ca70"
    "241a2bc57f4ee159a79bc57cf48e023c"))

; PTlen=128, AADlen=384, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "0fc8ae600fd3396716c3e88327545b5e4308eda1c25e076d1098fabb74a9f0a0"
    "c529787b4c756a2343f36280"
    (concatenate 'string
      "2c6ac22d787b70bf516f4bf72deb8f9514a588e5e53cb26980becd0d500bb23453d8ed874ec2514b"
      "813aa45d2dc36e6a")
    ""
    "7dc464c2735f446f9a3f92873688e6c3"
    "fd6d32ff9a090bb880371a678f37ecaa"))

; PTlen=128, AADlen=720, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "76a75e06f485ac3838993c635faf17bdc8f914a1d341e5bba014de44c37c2340"
    "acf54108e67dab53a4274a55"
    (concatenate 'string
      "863f751d65431b3aed0f09cef3bdaf81668e4790eed7de202c2edf35b09b57489c5c3184674718e9"
      "a06df5cb5d8ea5e24c5979081bac6a4ce78bada842633f2b06c12c54152be4db8d4925dfb5eb7c35"
      "b4c2e7065fe96fb23814")
    ""
    "b8c8429142a34305a463ba394c6c813c"
    "0267cff29f96e625dee8cb4ab29b6448"))

; PTlen=128, AADlen=720, Count=2, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "6d704dd097577fb901fd9e02c1e9a278c4b155d8d32ccac42de0dfeb860375b4"
    "b61a6b349e29948bf3bf8c83"
    (concatenate 'string
      "02ad29d7f311f6749b2b2fd1e710593c4589535b6e08b95048b57c7a251583be5a92bd5dca8249be"
      "b9628497433bf57595ee5918d825bfab291334335cca5ade4d18d341db974d90e4fe3ee38bab81f0"
      "b02f863be4f431f20f23")
    "97bce743a5f5478d001bcefd6128f34f"
    "2013c24491e7136aa0e91cd2ccd87adc"
    "464475f7d491183b46f62fd4dfbc5e58"))

; PTlen=104, AADlen=0, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "8b37c4b8cf634704920059866ad96c49e9da502c63fca4a3a7a4dcec74cb0610"
    "cb59344d2b06c4ae57cd0ea4"
    ""
    ""
    "66ab935c93555e786b775637a3"
    "d8733acbb564d8afaa99d7ca2e2f92a9"))

; PTlen=104, AADlen=0, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "a71dac1377a3bf5d7fb1b5e36bee70d2e01de2a84a1c1009ba7448f7f26131dc"
    "c5b60dda3f333b1146e9da7c"
    ""
    "5b87141335f2becac1a559e05f"
    "43af49ec1ae3738a20755034d6"
    "6f80b6ef2d8830a55eb63680a8dff9e0"))

; PTlen=104, AADlen=128, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "81e196b20b71adb6a239b580e51474137c8dc8d17764745fd02ceb456b6b5624"
    "65cc53fa7eac34c557e72e87"
    "f1c22cb0a2c33e7743ef355b6795830b"
    ""
    "5c70d88ac4e9404539e85623ab"
    "3ba8bf8228e4b2aca5adc8f3273a1b41"))

; PTlen=104, AADlen=128, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "2e54b0d8748141aa2348f47d548236ae1ce3d4cf33be8ec7c00a10999cd9a64b"
    "179d7a48bd6e32c099cb27b6"
    "12fe663798231f384fe4ac1db3fc3f89"
    "be6e65c851f5ca9b71a607255d"
    "32bd95c1e836ae5d388d758bdc"
    "9b7c419faad417b90261f78f82bc73f1"))

; PTlen=104, AADlen=160, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "de1bb0d8acd23457c593c490e45858698d9acb887cf12c4a2931ea14a010a985"
    "a787cb34d6f88921f036b833"
    "6ffa289ec67aa3c1f8b4068af8d9acadc434cfc2"
    ""
    "ca0e93b01a47910918c18f1d7a"
    "ef745fdf7d78d283b39a4597ca82f8cb"))

; PTlen=104, AADlen=160, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "6b879203e1a23c90bc4b92e4ee42001f8466b0a168a3b09df9b644182d8242ab"
    "3e05199e1d56ca0b120694c8"
    "b21100419dc0a8ea58ef372e5f07e841b2ee5568"
    "d167388250a59485b3dde40200"
    "ef4cd1b06520043c369f832448"
    "0ac846204a3a5299cef82d7a9b1748a8"))

; PTlen=104, AADlen=384, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "aa25af7152f30885df7685ede610642a8c25fd87defc0fbfd89060c9cc29cd60"
    "1f5044e3f08376d84e760c7b"
    (concatenate 'string
      "dda57f316d0dd0a15a0fbbfed9b6c51cf11242964cf1676a73050b2b93b8afc1e190f44aa3eb7e57"
      "7245f9aa4a7e13e2")
    "f36ec2c4900d906047092d1655"
    "00dfc2de0fa7ce4946b71ea300"
    "633024dd5927cdb153a0772f4358303f"))

; PTlen=104, AADlen=384, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "29e640cb29c4ef616d646123d5bb5c1bd75e843587d64eba90d50f0295437ff7"
    "4aede7cf9d70fb80c4ae2941"
    (concatenate 'string
      "91f9d7e7cf938990a458de56c4a1e9d288874dd6a546d6d41d9365c29ee9d45919b8f59b358d8e02"
      "ddb0120e24e60480")
    ""
    "697eb024c2ec39bc6cf9dd0eff"
    "56ca5aae42fb30b3a22c8cd7e7edbb6c"))

; PTlen=104, AADlen=720, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "886bff628eea3114ed1c62301414327d7d565fc1a39fd27cc92560ed42911144"
    "147bdedaff607fc47e2309cf"
    (concatenate 'string
      "217e54b1416c1f4ac698272ba5fb95bf2e28ddfa809a4f774629db920336bbfdd9b926ad37547056"
      "ff3d8c73f0f930e658dd483b6a2265c92c594e9fd0964fa0da6d0211601387ce5def855c03237056"
      "2e6c2b385cf5b9ae3364")
    "86a560da8d85631c31f979d250"
    "736f72611e2d132e6e1e5223a9"
    "5ada94656899a456638dbe120d741da6"))

; PTlen=104, AADlen=720, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "e7e85f27fbb7fb98b18827a475d9e436a232cb884448e6dc88fa91e7e62143d4"
    "53182059b753f2b8cd65d835"
    (concatenate 'string
      "cd5b88000f5fa6ee680eb1f5a58f4b9e29b2b4447473abaee46c0100bcf47a932edfe5b06af57085"
      "6e22f0eecd03e564bfd9b0e76aa7a0af7ec06670904d3788bbfad522cb2942d56298c0920844c72a"
      "49c01a383337acddce38")
    ""
    "63053970ac794cdcb541137bb0"
    "d227696559f40986538278761db8e874"))

; PTlen=256, AADlen=0, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "c3d99825f2181f4808acd2068eac7441a65bd428f14d2aab43fefc0129091139"
    "cafabd9672ca6c79a2fbdc22"
    ""
    "25431587e9ecffc7c37f8d6d52a9bc3310651d46fb0e3bad2726c8f2db653749"
    "84e5f23f95648fa247cb28eef53abec947dbf05ac953734618111583840bd980"
    "79651c875f7941793d42bbd0af1cce7c"))

; PTlen=256, AADlen=0, Count=3, FAIL.
(assert-event
  (check-gcm-vector :reject
    "a6da42afcc5b86f989910f7d27f29362a4e4a07ab9b7090d5820cbf97faf0729"
    "fa099d57bdcec5b25ee2e20d"
    ""
    ""
    "c70900c56aaedf2af746e834d39af7eed53b86b1e832d9f72bcf35ecf8144282"
    "44d3f379ca0c4afa71b147bc84d49143"))

; PTlen=256, AADlen=128, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "22ab50af434ac76377118aaa014c008d25e766b23e2d0488c1b2a3b720a9e89e"
    "123f018807b3f5368c38b1dd"
    "1c56bf07fdbddc8eebcd0712ab2c16ad"
    ""
    "b05cca6533e1f81c9751b42cd32158ac37841afae09eafde4cf51458ed6d234f"
    "f082c6743dca40f7b98ed44de872d46c"))

; PTlen=256, AADlen=128, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "f0eaf7b41b42f4500635bc05d9cede11a5363d59a6288870f527bcffeb4d6e04"
    "18f316781077a595c72d4c07"
    "42cade3a19204b7d4843628c425c2375"
    "400fb5ef32083b3abea957c4f068abad50c8d86bbf9351fa72e7da5171df38f9"
    "7a1b61009dce6b7cd4d1ea0203b179f1219dd5ce7407e12ea0a4c56c71bb791b"
    "4419180b0b963b7289a4fa3f45c535a3"))

; PTlen=256, AADlen=160, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "c70fcbba915478f66315a15ffc3b11d92c24cbf213cc858f8740713ed9493182"
    "5b413f5dbfccc6a7c65ff5c4"
    "ee7b3521f1363c1fcbbb24c2c65f7ecee99d457c"
    "f135e924c57ca538f72c700fb0c9c103a70fc1935797cfe08024397f1c1a8277"
    "2ab2d676861b2281d3f740f637c997e25569ec7352e1767ce4c4c9ed5a6ab15a"
    "9a4a3febec6413d461f26364b51237f3"))

; PTlen=256, AADlen=160, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "c444d2bc6b0f14b306d7afbf9b0c84d9f2fcd2730df6d656402a184143a4eeb1"
    "89a840f9fede6fb08cce158e"
    "aaade9efaed6435e3130b9c36d8a82d201cce2a8"
    ""
    "ff15d0cdaf9b5390018a881a759183ae5cf702b9550cac2de78ad2c6d0da5af1"
    "8655bd8d3213f0873d530c326a2fc15c"))

; PTlen=256, AADlen=384, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "42f6c25159b8655380f052dd5dad180e76813b60eb813665c5015f26cf32e8f1"
    "7248a5ed48f4f1b4a9db3826"
    (concatenate 'string
      "8e3c74f127dbfe29ac4de0a7c3240ee8aa8d38a82f38ad6b480236c8cd4232057a5502e936bfe222"
      "25830fa195a8afce")
    "9a329cb45b0093e9c00615137dd7dbd1f8b525999af3bfc222315f41817717a7"
    "26325c3463813a7d59d184a330ef80959637fa6db4f5db3062d3d2ec7e32d82a"
    "4f39c63d4f215d5b39a58853d3842175"))

; PTlen=256, AADlen=384, Count=2, FAIL.
(assert-event
  (check-gcm-vector :reject
    "fff8747f38466904e99409f9dd8ed202f0e1a3e9e4768fe7f3a0b39c523bbbef"
    "bd4ea7d286dfc0948145e37d"
    (concatenate 'string
      "d95546e9a05a8363f848419ce4d96f148a2d722f2bc15e5b6599b7eef1fb8ac52b3a2cf97cd6fecc"
      "67fa0bde6367b575")
    ""
    "e8b7aed2ece9207ec158dc6d9b6fbf941197964820a9b0e5d8d30969c89b3e77"
    "2379d116e1152171fbc184bc8b760845"))

; PTlen=256, AADlen=720, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "a0d27f0c13e847ba806f8a001262c9855d1d5bdbb39aaa630ad1d674bbb2e66f"
    "949d89f59dc0b03d5550fe59"
    (concatenate 'string
      "8ed3ca180df1c00a478fd51ed04b707111cf49637755d0ffd643a940e3852ef0c238a11a39024885"
      "aac6582620a0db871d4856272d6054a660705aaf05268d50a94758e59f106d5eb22f6e61b2d890e2"
      "0af40566bf715c4a0e94")
    ""
    "ff3d7ce48bf2a297ed4b14c50639995fc7c049bc5b7462e29473f01798575af0"
    "f30f13b7f89b1c6ede53a17e4caa5f15"))

; PTlen=256, AADlen=720, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "6fc9e26edc3989cd664d6b4d7310c45d94bb02f4442270a6ada600b81dd7ec7a"
    "121328cccef8e87a055e783d"
    (concatenate 'string
      "f9dfbad723ae30288a45b03439fdcd649136a300a78e12608215c8be084fe33a4441b69efabceb65"
      "c6365472f920d881895e04c8f1b7050e50005496f578d9d1c3bc2203f306faf08543921b373b651d"
      "de26cd69f51768b9a55f")
    "9e7c2b81f5e3ea441ff6d797507c0dac1b89df6d7c6468584cfae4a031c32766"
    "abf5e41d0426fc3918e335adbb1c470d0899cf7969eb16927b634825e5dcab99"
    "146794aad789988e9cca01affe0ef215"))

; PTlen=408, AADlen=0, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "4433db5fe066960bdd4e1d4d418b641c14bfcef9d574e29dcd0995352850f1eb"
    "0e396446655582838f27f72f"
    ""
    (concatenate 'string
      "d602c06b947abe06cf6aa2c5c1562e29062ad6220da9bc9c25d66a60bd85a80d4fbcc1fb4919b656"
      "6be35af9819aba836b8b47")
    (concatenate 'string
      "b0d254abe43bdb563ead669192c1e57e9a85c51dba0f1c8501d1ce92273f1ce7e140dcfac94757fa"
      "bb128caad16912cead0607")
    "ffd0b02c92dbfcfbe9d58f7ff9e6f506"))

; PTlen=408, AADlen=0, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "28ae911ee685872d906de12d7696351df8ef2234a74a95efa4ea15b327338fe0"
    "2fe6a815d4865181fade5fac"
    ""
    ""
    (concatenate 'string
      "1168442ef64656ef6577fb42c1919c84aae856388e4db9945bb8c9b8412bbe6458bc400444d5d2bf"
      "2630f83468f66f9e46e790")
    "b75f616fd1a3d6563b62b899e5a7e522"))

; PTlen=408, AADlen=128, Count=0, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "aeb3830cb9ce31cae7b1d47511bb2d3dcc2131714ace202b21b98820e7079792"
    "e7e87c45ec0a94c8e92353f1"
    "07d9bb1fa3aea7ceeefbedae87dcd713"
    (concatenate 'string
      "b4d0ecc410c430b61c11a1a42802858a0e9ee12f9a912f2f6b0570c99177f6de4bd79830cf9efb30"
      "759055e1f70d21e3f74957")
    (concatenate 'string
      "b20542b61b8fa6f847198334cb82fdbcb2311be855a6b2b3662bdb06ff0796238bea092a8ea21b58"
      "5d38ace950378f41224269")
    "3bdd1d0cc2bbcefffe0ed2121aecbd00"))

; PTlen=408, AADlen=128, Count=1, FAIL.
(assert-event
  (check-gcm-vector :reject
    "bcbf4f8694cbc2f2560253dd12a89cf5eca6ec72203bae092652199565c27c2e"
    "9967fbab1a6498681c958e96"
    "2145cea37ce88228bbc1812b58615b16"
    ""
    (concatenate 'string
      "7fbf44ef67832284da11f929ab5af428153c851cae56052133913d207d2c80ec9b2a84549420339e"
      "496d48c73b64bbf8c5964a")
    "3a09823f4d09205929fe178690dfbf75"))

; PTlen=408, AADlen=160, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "e9d381a9c413bee66175d5586a189836e5c20f5583535ab4d3f3e612dc21700e"
    "23e81571da1c7821c681c7ca"
    "6f39c9ae7b8e8a58a95f0dd8ea6a9087cbccdfd6"
    ""
    (concatenate 'string
      "a25f3f580306cd5065d22a6b7e9660110af7204bb77d370f7f34bee547feeff7b32a596fce29c904"
      "0e68b1589aad48da881990")
    "5b6dcd70eefb0892fab1539298b92a4b"))

; PTlen=408, AADlen=160, Count=2, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "6450d4501b1e6cfbe172c4c8570363e96b496591b842661c28c2f6c908379cad"
    "7e4262035e0bf3d60e91668a"
    "f1c522f026e4c5d43851da516a1b78768ab18171"
    (concatenate 'string
      "17449e236ef5858f6d891412495ead4607bfae2a2d735182a2a0242f9d52fc5345ef912dbe16f3bb"
      "4576fe3bcafe336dee6085")
    (concatenate 'string
      "5a99b336fd3cfd82f10fb08f7045012415f0d9a06bb92dcf59c6f0dbe62d433671aacb8a1c52ce7b"
      "bf6aea372bf51e2ba79406")
    "fe93b01636f7bb0458041f213e98de65"))

; PTlen=408, AADlen=384, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "ae02edd322afbf5002a22f6d745f6b93c946d34089a9943fcf9114060b942b74"
    "f345788b7cf2a0f5e1e6fdcf"
    (concatenate 'string
      "d08ecc2575a5cce9190815e0ac2874aae09c11c606963c365d8bde182b6a7ccdaa2489a1e1f82e8b"
      "d1bdc890f842ecd2")
    ""
    (concatenate 'string
      "403946a53b57fd644d2033e9feb5e70ee0d7760c2d4136033b26edf22d1eb430a22b5641fe11cbff"
      "9ea704630465eaede5fa5b")
    "154a3811c02b635a0400577e82a486dd"))

; PTlen=408, AADlen=384, Count=1, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "075217d7166c88d5247ecbf3d78f67755d4d39a4707310e44e11e6821a58ad4a"
    "b6fa6e0e41aa40ceb0b8cd08"
    (concatenate 'string
      "173abc7d928b779269add386911f254648b326715b2fd467dc7d7aab8809cea0f272f5ac1f9cafac"
      "e6653445a272c356")
    (concatenate 'string
      "7737d48b507ac2bacaa42765c7104082cb6b95078159b53ed8290128c68c1c35bbe93358b7efda9f"
      "ce36af8f96daffbf747b1d")
    (concatenate 'string
      "c56dfcb147716d407536336a865d231ac0e94cf49d6e2d997f7ae2056fc4c646b6d5b27e0220d8d6"
      "d8a4d7ab51cdcf406ce289")
    "3dd38b731ece2943a62ac8e23955145a"))

; PTlen=408, AADlen=720, Count=0, FAIL.
(assert-event
  (check-gcm-vector :reject
    "e36aca93414b13f5313e76a7244588ee116551d1f34c32859166f2eb0ac1a9b7"
    "e9e701b1ccef6bddd03391d8"
    (concatenate 'string
      "6a08fe6e55a08f283cec4c4b37676e770f402af6102f548ad473ec6236da764f7076ffd41bbd9611"
      "b439362d899682b7b0f839fc5a68d9df54afd1e2b3c4e7d072454ee27111d52193d28b9c4f925d2a"
      "8b451675af39191a2cba")
    ""
    (concatenate 'string
      "5b059ac6733b6de0e8cf5b88b7301c02c993426f71bb12abf692e9deeacfac1ff1644c87d4df1300"
      "28f515f0feda636309a24d")
    "43c7c9c93cc265fc8e192000e0417b5b"))

; PTlen=408, AADlen=720, Count=4, PASS.
(assert-event
  (check-gcm-vector :decrypt
    "5f72046245d3f4a0877e50a86554bfd57d1c5e073d1ed3b5451f6d0fc2a8507a"
    "ea6f5b391e44b751b26bce6f"
    (concatenate 'string
      "9b3a68c941d42744673fb60fea49075eae77322e7e70e34502c115b6495ebfc796d6290807653c6b"
      "53cd84281bd0311656d0013f44619d2748177e99e8f8347c989a7b59f9d8dcf00f31db0684a4a83e"
      "037e8777bae55f799b0d")
    (concatenate 'string
      "b0a881b751cc1eb0c912a4cf9bd971983707dbd2411725664503455c55db25cdb19bc669c2654a3a"
      "8011de6bf7eff3f9f07834")
    (concatenate 'string
      "0e6e0b2114c40769c15958d965a14dcf50b680e0185a4409d77d894ca15b1e698dd83b3536b18c05"
      "d8cd0873d1edce8150ecb5")
    "fdaaff86ceb937502cd9012d03585800"))
