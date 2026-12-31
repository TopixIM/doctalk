
{} (:schema-version |1)
  :modules $ {}
    |Cumulo/cumulo-reel.calcit $ {} (:commit |962a40deccbd746fb9dae6ba9226ff0f7cd7c74d)
      :ref-kind :tag
      :reference |0.5.3
      :repository |Cumulo/cumulo-reel.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |Respo/respo-message.calcit |0.5.2
        |Respo/respo-ui.calcit |0.21.0
        |Respo/respo.calcit |0.24.0
        |calcit-lang/js-ffi |0.2.59
        |calcit-lang/recollect |0.5.4
        |mvc-works/ws-edn.calcit |0.3.28
    |Cumulo/cumulo-util.calcit $ {} (:commit |436587d3ee1359b157a8c73bb9984d5b47d331cf)
      :ref-kind :tag
      :reference |0.0.75
      :repository |Cumulo/cumulo-util.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.52
    |Respo/respo-message.calcit $ {} (:commit |4ee3961d0a3ae03c5e9ba67acf541a292e879779)
      :ref-kind :tag
      :reference |0.5.2
      :repository |Respo/respo-message.calcit
      :dependencies $ {} (|Respo/respo-ui.calcit |0.21.0)
        |Respo/respo.calcit |0.24.0
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-router.calcit $ {} (:commit |9e2fb5d77f14a53e16d692b252623e1c62793690)
      :ref-kind :tag
      :reference |0.13.2
      :repository |Respo/respo-router.calcit
      :dependencies $ {} (|Respo/respo.calcit |0.24.0)
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-ui.calcit $ {} (:commit |90beee563e4846496c83730d7b54f24c786c60cd)
      :ref-kind :tag
      :reference |0.21.0
      :repository |Respo/respo-ui.calcit
      :dependencies $ {} (|Respo/respo-router.calcit |0.13.2)
        |Respo/respo.calcit |0.24.0
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo.calcit $ {} (:commit |1c9f628c36e3462f3bff8544e7efe2cd8d8cb690)
      :ref-kind :tag
      :reference |0.24.0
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
    |calcit-lang/recollect $ {} (:commit |f43c32e738fde4b2b6d3d9dc7b4cd5822f3ecadf)
      :ref-kind :tag
      :reference |0.5.4
      :repository |calcit-lang/recollect
      :dependencies $ {}
    |mvc-works/ws-edn.calcit $ {} (:commit |801c4e6ad1882ad618244c70798854a15d2f2951)
      :ref-kind :tag
      :reference |0.3.28
      :repository |mvc-works/ws-edn.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |calcit-lang/js-ffi |0.2.52
