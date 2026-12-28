
{} (:schema-version |1)
  :modules $ {}
    |Cumulo/cumulo-reel.calcit $ {} (:commit |f70e6d6efa4d4f4d5861b9dfff444ec26f04f2e5)
      :ref-kind :tag
      :reference |0.5.0
      :repository |Cumulo/cumulo-reel.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |Respo/respo-message.calcit |0.5.0
        |Respo/respo-ui.calcit |0.17.0
        |Respo/respo.calcit |0.21.0
        |calcit-lang/js-ffi |0.2.57
        |calcit-lang/recollect |0.5.2
        |mvc-works/ws-edn.calcit |0.3.28
    |Cumulo/cumulo-util.calcit $ {} (:commit |436587d3ee1359b157a8c73bb9984d5b47d331cf)
      :ref-kind :tag
      :reference |0.0.75
      :repository |Cumulo/cumulo-util.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.52
    |Respo/respo-message.calcit $ {} (:commit |e0c4403889b0e2778832eef67e28301b18e56cbd)
      :ref-kind :tag
      :reference |0.5.0
      :repository |Respo/respo-message.calcit
      :dependencies $ {} (|Respo/respo-ui.calcit |0.17.0)
        |Respo/respo.calcit |0.21.0
        |calcit-lang/js-ffi |0.2.55
    |Respo/respo-router.calcit $ {} (:commit |a3eba262b2710e5bfb54c9277950010fd5768478)
      :ref-kind :tag
      :reference |0.12.42
      :repository |Respo/respo-router.calcit
      :dependencies $ {} (|Respo/respo.calcit |0.21.0)
        |calcit-lang/js-ffi |0.2.55
    |Respo/respo-ui.calcit $ {} (:commit |2503dabb7ae63f1a5993b1ef023c4d0333b5d02f)
      :ref-kind :tag
      :reference |0.17.0
      :repository |Respo/respo-ui.calcit
      :dependencies $ {} (|Respo/respo-router.calcit |0.12.42)
        |Respo/respo.calcit |0.21.0
        |calcit-lang/js-ffi |0.2.55
    |Respo/respo.calcit $ {} (:commit |ff99569f75200ab1ff8450e06a6d220c75a3b417)
      :ref-kind :tag
      :reference |0.21.1
      :repository |Respo/respo.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.55
    |calcit-lang/calcit-wss $ {} (:commit |d4b0fcade36c440e9263d4e154e088b78913bac6)
      :ref-kind :tag
      :reference |0.3.12
      :repository |calcit-lang/calcit-wss
      :dependencies $ {}
    |calcit-lang/calcit.std $ {} (:commit |1fa03b15544ba6881b068377aff16c062f229339)
      :ref-kind :tag
      :reference |0.3.3
      :repository |calcit-lang/calcit.std
      :dependencies $ {}
    |calcit-lang/js-ffi $ {} (:commit |677bd7730cacf26e46af310e828405393c51a223)
      :ref-kind :tag
      :reference |0.2.57
      :repository |calcit-lang/js-ffi
      :dependencies $ {}
    |calcit-lang/recollect $ {} (:commit |229c99293a39cf30e3ea9803b4dc4960921ed8b0)
      :ref-kind :tag
      :reference |0.5.2
      :repository |calcit-lang/recollect
      :dependencies $ {}
    |mvc-works/ws-edn.calcit $ {} (:commit |801c4e6ad1882ad618244c70798854a15d2f2951)
      :ref-kind :tag
      :reference |0.3.28
      :repository |mvc-works/ws-edn.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |calcit-lang/js-ffi |0.2.52
