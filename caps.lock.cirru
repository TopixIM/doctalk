
{} (:schema-version |1)
  :modules $ {}
    |Cumulo/cumulo-reel.calcit $ {} (:commit |3baaed9540548a3a42234fad48bf7773c50ed0da)
      :ref-kind :tag
      :reference |0.5.2
      :repository |Cumulo/cumulo-reel.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |Respo/respo-message.calcit |0.5.1
        |Respo/respo-ui.calcit |0.19.0
        |Respo/respo.calcit |0.22.1
        |calcit-lang/js-ffi |0.2.59
        |calcit-lang/recollect |0.5.2
        |mvc-works/ws-edn.calcit |0.3.28
    |Cumulo/cumulo-util.calcit $ {} (:commit |436587d3ee1359b157a8c73bb9984d5b47d331cf)
      :ref-kind :tag
      :reference |0.0.75
      :repository |Cumulo/cumulo-util.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.52
    |Respo/respo-message.calcit $ {} (:commit |681994bb85b2257fb02c9ae027661f8544200092)
      :ref-kind :tag
      :reference |0.5.1
      :repository |Respo/respo-message.calcit
      :dependencies $ {} (|Respo/respo-ui.calcit |0.19.0)
        |Respo/respo.calcit |0.22.1
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-router.calcit $ {} (:commit |be5fc34346ea3db94aeabef4ae06d66d846cd811)
      :ref-kind :tag
      :reference |0.13.0
      :repository |Respo/respo-router.calcit
      :dependencies $ {} (|Respo/respo.calcit |0.22.0)
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-ui.calcit $ {} (:commit |c26cf2090314f22f426ed8f44868897e6939d34a)
      :ref-kind :tag
      :reference |0.19.0
      :repository |Respo/respo-ui.calcit
      :dependencies $ {} (|Respo/respo-router.calcit |0.13.0)
        |Respo/respo.calcit |0.22.1
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo.calcit $ {} (:commit |115ae9caf477e91b7c9facf0426b89251dc9974c)
      :ref-kind :tag
      :reference |0.22.2
      :repository |Respo/respo.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.59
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
    |calcit-lang/js-ffi $ {} (:commit |b51b44bbd8c320181953c46af0f351b81ff14390)
      :ref-kind :tag
      :reference |0.2.59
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
