
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:description |) (:init-fn 'app.client/main!) (:mode :js) (:reload-fn 'app.client/reload!) (:target :browser)
      :feature-policy $ {}
      :modules $ [] |respo.calcit/ |recollect/ |respo-ui.calcit/ |ws-edn.calcit/ |cumulo-util.calcit/ |respo-message.calcit/ |cumulo-reel.calcit/ |js-ffi/
      :type-slots $ {} $ :dispatch-op 'app.schema/ClientOp
    :server $ {} (:description |) (:init-fn 'app.server/main!) (:mode :native) (:reload-fn 'app.server/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ [] |recollect/ |cumulo-util.calcit/ |cumulo-reel.calcit/ |calcit.std/ |calcit-wss/
      :type-slots $ {}
    :wasi-host $ {} (:description |) (:init-fn 'app.wasi-host/main!) (:mode :native) (:reload-fn 'app.wasi-host/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ [] |calcit-wss/ |calcit.std/
      :type-slots $ {}
    :wasi-server $ {} (:description |) (:init-fn 'app.wasi-server/main!) (:mode :native) (:reload-fn 'app.wasi-server/reload!) (:target :wasm)
      :feature-policy $ {}
      :modules $ [] |recollect/ |calcit.std/ |cumulo-reel.calcit/ |calcit-wss/
      :type-slots $ {}
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*states $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *states
            {} $ :cursor $ []
          :examples $ []
          :schema $ quote $ Ref (Map respo.schema/CoordKey respo.schema/StateValue)
        '*store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *store None
          :examples $ []
          :schema $ quote $ Ref (Option edn-diff/TwigVal)
        'connect! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect! ()
            let
                location $ js-ffi.browser/location-host
                params $ js-ffi.shared/search-params-create $ .-search location
                host $ .unwrap-or (js-ffi.shared/search-params-get params |host) (.-hostname location)
                port $ .unwrap-or (js-ffi.shared/search-params-get params |port)
                  str $ :port config/site
                opened $ fn (event)
                  hint-fn $ Fn js-ffi.browser/EventHost (-> Unit) (:features :io :js-ffi :state)
                  simulate-login!
                  , &unit
                closed $ fn (event)
                  hint-fn $ Fn js-ffi.browser/EventHost (-> Unit) (:features :io :js-ffi :state)
                  reset! *store None
                  js-ffi.shared/console-error! "|Lost connection!"
                  , &unit
                received $ fn (raw)
                  hint-fn $ Fn EdnValue (-> Unit) (:features :io :js-ffi :state)
                  on-server-data raw
                  , &unit
              ws-edn.client/ws-connect-typed! (str |ws:// host |: port)
                ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms None :class-mapper $ {}
                ws-edn.client/ClientCallbacks :on-open (Some opened) :on-close (Some closed) :on-error None :on-data $ Some received
              , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch-action! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch-action! (action)
            match action
              (:states cursor state)
                reset! *states $ update-state-map-path @*states cursor state
              (:login/state cursor state)
                reset! *states $ update-state-map-path @*states cursor state
              (:effect/connect) (connect!)
              (:session/remove-message id)
                send-op! :session/remove-message $ Some $ {} (:id id)
              (:user/log-in data)
                send-op! :user/log-in $ Some $ schema/credentials-to-wire data
              (:user/sign-up data)
                send-op! :user/sign-up $ Some $ schema/credentials-to-wire data
              (:user/log-out) (send-op! :user/log-out None)
              (:router/change data)
                send-op! :router/change $ Some data
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/ClientOp (-> Unit) (:features :io :state)
        'hud-notify! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn hud-notify! (kind message)
            let
                f $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
              f kind message
            , &unit
          :examples $ []
          :schema $ quote $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            render-app!
            connect!
            add-watch! *store :changes $ fn (store prev) (render-app!)
            add-watch! *states :changes $ fn (states prev) (render-app!)
            on-page-touch $ fn () $ if (.none? @*store) (connect!) &unit
            println "|App started!"
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'mount-target $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mount-target ()
            .unwrap $ respo.ffi.browser/query-selector |.app
          :examples $ []
          :schema $ quote $ Fn (-> respo.dom/DomElement) (:features :js-ffi)
        'on-server-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-server-data (data)
            match data
              (:list items)
                if
                  = 2 $ .len items
                  match
                    .unwrap $ get items 0
                    (:tag kind)
                      if (= kind |patch)
                        match
                          .unwrap $ get items 1
                          (:list raw-changes)
                            match (edn-diff/edn->twig-changes raw-changes)
                              (:err detail) (println "|invalid patch changes:" detail)
                              (:ok changes)
                                let
                                    base $ match @*store
                                      (:some current) current
                                      (:none) (edn-diff/TwigVal :nil)
                                  match (edn-diff/try-patch-twig-val base changes)
                                    (:err err)
                                      println "|patch failed:" $ edn-diff/twig-patch-error-message err
                                    (:ok next-twig)
                                      match next-twig
                                        (:nil) (reset! *store None)
                                        _ $ reset! *store $ Some next-twig
                          _ $ println "|invalid patch payload:" data
                        println "|unknown server data kind:" kind
                    _ $ println "|unknown server data:" data
                  println "|unknown server data:" data
              _ $ println "|unknown server data:" data
            , &unit
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! ()
            if
              or (js-present? client-errors) (js-present? server-errors)
              hud-notify! |error $ str client-errors &newline server-errors
              do (hud-notify! |inactive nil) (remove-watch! *store :changes) (remove-watch! *states :changes) (clear-cache!) (render-app!)
                add-watch! *store :changes $ fn (store prev) (render-app!)
                add-watch! *states :changes $ fn (states prev) (render-app!)
                println "|Code updated."
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-app! ()
            let
                store-map $ .map @*store $ fn (twig)
                  hint-fn $ Fn edn-diff/TwigVal $ -> (Map Tag EdnValue)
                  schema/edn-tag-map $ edn-diff/twig-val->edn twig
              render! (mount-target) (comp-container @*states store-map)
                fn (action)
                  hint-fn $ Fn schema/ClientOp (-> Unit) (:features :io :state)
                  dispatch-action! action
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'send-op! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn send-op! (op data)
            when config/dev? $ if
              contains? (#{} :user/log-in :user/sign-up) op
              println |Dispatch op
              println |Dispatch op data
            match data
              (:some value)
                ws-send! $ assert-type
                  {} (:kind :op) (:op op) (:data value)
                  Map Tag schema/WireEnvelopeValue
              (:none)
                ws-send! $ assert-type
                  {} (:kind :op) (:op op) (:data nil)
                  Map Tag $ JsNullish Tag
            , &unit
          :examples $ []
          :schema $ quote $ Fn Tag (Option schema/WirePayload) (-> Unit) (:features :io :state)
        'simulate-login! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn simulate-login! ()
            match
              js-ffi.browser/storage-get $ :storage-key config/site
              (:some text)
                do (println "|Found storage.")
                  match (edn:parse text)
                    (:ok parsed)
                      dispatch-action! $ schema/ClientOp :user/log-in $ schema/decode-credentials parsed
                    (:err err) (println "|Failed to parse stored credentials:" err)
              (:none) (println "|Found no storage.")
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.client
          :require
            respo.core :refer $ render! clear-cache! realize-ssr!
            respo.cursor :refer $ update-state-map-path
            respo.schema :as respo.schema
            app.comp.container :refer $ comp-container
            app.schema :as schema
            app.config :as config
            ws-edn.client :refer $ ws-connect! ws-send!
            recollect.edn-diff :as edn-diff
            cumulo-util.core :refer $ on-page-touch
            |bottom-tip :default hud!
            |./calcit.build-errors.mjs :default client-errors
            |../js-out/calcit.build-errors.mjs :default server-errors
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'ContainerState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct ContainerState (:demo String)
          :examples $ []
          :schema $ quote StructDef
        'comp-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-container (states store)
            match store
              (:none)
                div ({}) (comp-offline)
              (:some fields)
                let
                    state $ match (get states :data)
                      (:some raw-state)
                        if
                          .none? $ nil->option raw-state
                          ContainerState :demo |
                          decode-map-as raw-state 'app.comp.container/ContainerState
                      (:none) (ContainerState :demo |)
                    logged-in? $ schema/decode-nullable-field fields :logged-in? schema/decode-edn-bool
                    router $ schema/decode-nullable-field fields :router $ fn (value)
                      hint-fn $ Fn EdnValue $ -> (Map Tag EdnValue)
                      match value
                        (:nil) ({})
                        _ $ schema/edn-tag-map value
                    route $ schema/decode-optional-field router :name schema/decode-edn-tag
                    session-messages $ match (get fields :session)
                      (:none) ({})
                      (:some sess-edn)
                        match sess-edn
                          (:nil) ({})
                          _ $ schema/decode-nullable-field (schema/edn-tag-map sess-edn) :messages schema/decode-messages
                  div
                    {} $ :style $ .merge ui/global ui/fullscreen ui/column
                    comp-navigation logged-in? $ schema/decode-optional-field fields :count schema/decode-edn-number
                    if logged-in?
                      match route
                        (:some route-name)
                          match route-name
                            :home $ respo.schema/RenderNode :element $ div
                              {} $ :style $ {} (:padding |8px)
                              input $ {} (:style ui/input)
                                :value $ :demo state
                              space-x 8
                              <> "|demo page"
                              pre $ {} $ :inner-text
                                str "|backend data" $ .to-edn $ schema/tag-map->edn fields
                            :profile $ respo.schema/RenderNode :component $ comp-profile
                              schema/decode-nullable-field fields :user $ fn (value)
                                hint-fn $ Fn EdnValue $ -> (Option String)
                                match value
                                  (:nil) None
                                  _ $ schema/decode-optional-field (schema/edn-tag-map value) :name schema/decode-edn-string
                              schema/decode-nullable-field router :data app.schema/decode-members
                            _ $ respo.schema/RenderNode :element $ <>
                              .to-edn $ schema/tag-map->edn router
                        (:none)
                          respo.schema/RenderNode :element $ <> $ .to-edn (schema/tag-map->edn router)
                      respo.schema/RenderNode :component $ comp-login $ match
                        get-state-at states $ [] :login :data
                        (:some login-data)
                          {}
                            :cursor $ [] :login
                            :data login-data
                        (:none)
                          {} $ :cursor $ [] :login
                    comp-status-color $ schema/decode-optional-field fields :color schema/decode-edn-string
                    if dev?
                      Some $ comp-inspect |Store fields $ {} (:bottom 0) (:left 0) (:max-width |100%)
                      , None
                    comp-messages session-messages ({})
                      fn (info d!)
                        hint-fn $ Fn (Map Tag respo-message.schema/MessageField)
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                        match (get info :id)
                          (:some id)
                            d! $ app.schema/ClientOp :session/remove-message $ decode-map-as id 'String
                          (:none) &unit
                    if dev?
                      Some $ comp-reel (schema/decode-nullable-field fields :reel-length schema/decode-edn-number) ({})
                      , None
          :examples $ []
          :schema $ quote $ Fn (Map respo.schema/CoordKey respo.schema/StateValue)
            Option $ Map Tag EdnValue
            -> respo.schema/Component
            :features :io
        'comp-offline $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-offline ()
            div
              {} $ :style $ .merge ui/global ui/fullscreen ui/column-dispersive
                {} $ :background-color $ :theme config/site
              div $ {} $ :style
                {} $ :height 0
              div $ {} $ :style
                {}
                  :background-image $ str "|url(" (:icon config/site) "|)"
                  :width 128
                  :height 128
                  :background-size :contain
              div
                {}
                  :style $ {} (:cursor :pointer) (:line-height |32px)
                  :on-click $ fn (e d!)
                    hint-fn $ Fn respo.schema/RespoEvent
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                    d! $ app.schema/ClientOp :effect/connect
                <> "|No connection..." $ {} (:font-family ui/font-fancy) (:font-size 24)
          :examples $ []
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-status-color (color)
            let
                size 24
                base-style $ {} (:width size) (:height size) (:position :absolute) (:bottom 60) (:left 8) (:border-radius |50%) (:opacity 0.6) (:pointer-events :none)
              div $ {} $ :style
                match color
                  (:some value) (assoc base-style :background-color value)
                  (:none) base-style
          :examples $ []
          :schema $ quote $ Fn (Option String) (-> respo.schema/Component)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.container
          :require
            hsl.core :refer $ hsl
            respo-ui.core :as ui
            respo.core :refer $ defcomp <> >> div span button input pre
            respo.comp.inspect :refer $ comp-inspect
            respo.comp.space :refer $ space-x
            app.comp.navigation :refer $ comp-navigation
            app.comp.profile :refer $ comp-profile
            app.comp.login :refer $ comp-login
            respo-message.comp.messages :refer $ comp-messages
            cumulo-reel.comp.reel :refer $ comp-reel
            app.config :refer $ dev?
            app.schema :as schema
            app.config :as config
            respo.cursor :refer $ get-state-at
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'LoginState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct LoginState (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'comp-login $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-login (states)
            let
                cursor $ decode-map-as
                  .unwrap $ get states :cursor
                  List app.schema/StateKey
                state $ read-login-state states
              div
                {} $ :style $ .merge ui/flex ui/center
                div ({})
                  div
                    {} $ :style $ {}
                    div ({})
                      input $ {} (:placeholder |Username)
                        :value $ :username state
                        :style ui/input
                        :on-input $ fn (e d!)
                          hint-fn $ Fn respo.schema/RespoEvent
                            Fn *dispatch-op $ -> Unit
                            -> Unit
                          d! $ app.schema/ClientOp :login/state cursor $ {}
                            :username $ respo.core/event-value e
                            :password $ :password state
                    space-y 8
                    div ({})
                      input $ {} (:placeholder |Password)
                        :value $ :password state
                        :style ui/input
                        :on-input $ fn (e d!)
                          hint-fn $ Fn respo.schema/RespoEvent
                            Fn *dispatch-op $ -> Unit
                            -> Unit
                          d! $ app.schema/ClientOp :login/state cursor $ {}
                            :username $ :username state
                            :password $ respo.core/event-value e
                  space-y 8
                  div
                    {} $ :style $ {} (:text-align :right)
                    span $ {} (:inner-text "|Sign up")
                      :style $ .merge ui/link
                      :on-click $ on-submit (:username state) (:password state) true
                    space-x 8
                    span $ {} (:inner-text "|Log in")
                      :style $ .merge ui/link
                      :on-click $ on-submit (:username state) (:password state) false
          :examples $ []
          :schema $ quote $ Fn (Map respo.schema/CoordKey respo.schema/StateValue) (-> respo.schema/Component)
        'initial-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def initial-state (LoginState :username | :password |)
          :examples $ []
          :schema $ quote LoginState
        'on-submit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              hint-fn $ Fn respo.schema/RespoEvent
                Fn *dispatch-op $ -> Unit
                -> Unit
                :features :js-ffi
              dispatch! $ if signup?
                app.schema/ClientOp :user/sign-up $ app.schema/Credentials :username username :password password
                app.schema/ClientOp :user/log-in $ app.schema/Credentials :username username :password password
              persist-login! username password
          :examples $ []
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn *dispatch-op $ -> Unit
              -> Unit
              :features :js-ffi
        'persist-login! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-login! (username password)
            js-ffi.browser/storage-set! (:storage-key config/site)
              format-cirru-edn $ [] username password
          :examples $ []
          :schema $ quote $ Fn String String (-> Unit) (:features :js-ffi)
        'read-login-state $ %{} 'CodeEntry
          :doc "|Decode only the local credential data; the surrounding Respo cursor map can legitimately retain mixed Tag/String/Number child keys, as defined by respo.core/>>. Do not cast or decode that heterogeneous key space into Tag-only state."
          :code $ quote $ defn read-login-state (states)
            match (get states :data)
              (:some raw-state)
                if (= raw-state None) initial-state $ decode-map-as raw-state 'app.comp.login/LoginState
              (:none) initial-state
          :examples $ []
          :schema $ quote $ Fn (Map respo.schema/CoordKey respo.schema/StateValue) (-> LoginState)
          :tests $ [] $ %{} 'TestEntry (:name |missing-null-and-stored-credentials)
            :code $ quote $ do
              assert= initial-state $ read-login-state $ {}
              assert= initial-state $ read-login-state $ {} (:data None)
              let
                  state $ read-login-state $ {}
                    :data $ {} (:username "|迁移用户🐈") (:password |secret031)
                assert= "|迁移用户🐈" $ :username state
                assert= |secret031 $ :password state
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.login
          :require
            respo.core :refer $ defcomp <> div input button span
            respo.comp.space :refer $ space-x space-y
            respo.comp.inspect :refer $ comp-inspect
            respo-ui.core :as ui
            app.schema :as schema
            app.config :as config
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {} $ 'comp-navigation
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-navigation (logged-in? count-members)
            div
              {} $ :style $ .merge ui/row-center
                {} (:height 48) (:justify-content :space-between) (:padding "|0 16px") (:font-size 16)
                  :border-bottom $ str "|1px solid " $ hsl 0 0 0 0.1
                  :font-family ui/font-fancy
              div
                {}
                  :on-click $ fn (e d!)
                    hint-fn $ Fn respo.schema/RespoEvent
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                    d! $ app.schema/ClientOp :router/change $ {} (:name :home)
                  :style $ {} $ :cursor :pointer
                <> $ :title config/site
              div
                {}
                  :style $ {} $ :cursor |pointer
                  :on-click $ fn (e d!)
                    hint-fn $ Fn respo.schema/RespoEvent
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                    d! $ app.schema/ClientOp :router/change $ {} (:name :profile)
                <> $ if logged-in? |Me |Guest
                space-x 8
                <> $ match count-members
                  (:some n) (str n)
                  (:none) |
          :examples $ []
          :schema $ quote $ Fn Bool (Option Number) (-> respo.schema/Component)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.navigation
          :require
            respo.util.format :refer $ hsl
            respo-ui.core :as ui
            respo.comp.space :refer $ space-x
            respo.core :refer $ defcomp <> span div
            app.config :as config
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {}
        'comp-profile $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-profile (username members)
            div
              {} $ :style $ .merge ui/flex
                {} $ :padding 16
              div
                {} $ :style $ {} (:font-family ui/font-fancy) (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ .unwrap-or username |
              space-y 16
              div
                {} $ :style ui/row
                <> |Members:
                space-x 8
                list->
                  {} $ :style ui/row
                  map-list-kv members $ fn (k username)
                    [] k $ div
                      {} $ :style $ {} (:padding "|0 8px")
                        :border $ str "|1px solid " $ hsl 0 0 80
                        :border-radius |16px
                        :margin "|0 4px"
                      <> $ .unwrap-or username |
              space-y 48
              div ({})
                button
                  {}
                    :style $ .merge ui/button
                    :on-click $ fn (e d!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :io :js-ffi
                      refresh-location!
                  <> |Refresh
                space-x 8
                button
                  {}
                    :style $ .merge ui/button $ {} (:color :red) (:border-color :red)
                    :on-click $ fn (e dispatch!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :js-ffi
                      dispatch! $ app.schema/ClientOp :user/log-out
                      remove-storage! $ str $ :storage-key config/site
                  <> "|Log out"
          :examples $ []
          :schema $ quote $ Fn (Option String)
            Map Number $ Option String
            -> respo.schema/Component
            :features :io
        'refresh-location! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn refresh-location! ()
            js-ffi.browser/location-replace! $ str
              .-origin $ js-ffi.browser/location-host
              , |?time= $ unix-time-ms
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi)
        'remove-storage! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-storage! (storage-key) (js-ffi.browser/storage-remove! storage-key)
          :examples $ []
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.profile
          :require
            respo.util.format :refer $ hsl
            app.schema :as schema
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> <> span div button
            respo.comp.space :refer $ space-x space-y
            app.config :as config
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'dev? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :examples $ []
          :schema $ quote Bool
        'site $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def site
            app.schema/SiteConfig :port 5021 :title |Cumulo :icon |http://cdn.tiye.me/logo/cumulo.png :theme |#eeeeff :storage-key |workflow-storage-calcit :storage-file |storage.cirru
          :examples $ []
          :schema $ quote app.schema/SiteConfig
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ClientOp $ %{} 'CodeEntry
          :doc "|Actions dispatched by client components. Server-bound actions are forwarded through the websocket."
          :code $ quote $ defenum ClientOp
            :states (List app.schema/StateKey) EdnValue
            :login/state (List app.schema/StateKey) (Map Tag String)
            :effect/connect
            :session/remove-message String
            :user/log-in app.schema/Credentials
            :user/sign-up app.schema/Credentials
            :user/log-out
            :router/change $ Map Tag Tag
          :examples $ []
          :schema $ quote EnumDef
        'Credentials $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Credentials (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'Database $ %{} 'CodeEntry
          :doc "|Native domain model; legacy storage/wire is still Map through database-to-wire. extra preserves unknown root fields such as prototype :pages."
          :code $ quote $ defstruct Database
            :sessions $ Map Number app.schema/Session
            :users $ Map String app.schema/User
            :extra $ Map Tag EdnValue
          :examples $ []
          :schema $ quote StructDef
        'ServerOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ServerOp (:session/connect) (:session/disconnect) (:session/remove-message String) (:user/log-in app.schema/Credentials) (:user/sign-up app.schema/Credentials) (:user/log-out)
            :router/change $ Map Tag EdnValue
            :unknown Tag EdnValue
          :examples $ []
          :schema $ quote EnumDef
        'Session $ %{} 'CodeEntry
          :doc "|Typed native session. Router and message interoperability maps remain explicit reviewed boundaries; unknown session fields survive decode/encode via extra."
          :code $ quote $ defstruct Session (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router $ Map Tag EdnValue
            :messages $ Map String $ Map Tag String
            :extra $ Map Tag EdnValue
          :examples $ []
          :schema $ quote StructDef
        'SiteConfig $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct SiteConfig (:port Number) (:title String) (:icon String) (:theme String) (:storage-key String) (:storage-file String)
          :examples $ []
          :schema $ quote StructDef
        'StateKey $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion StateKey Tag String Number
          :examples $ []
          :schema $ quote UnionDef
        'User $ %{} 'CodeEntry
          :doc "|Typed stored account, with Option only inside the native model. extra preserves unknown non-core account fields; wire uses the original Map fields and nil for absent nickname/avatar."
          :code $ quote $ defstruct User (:id String) (:name String) (:password String)
            :nickname $ Option String
            :avatar $ Option String
            :extra $ Map Tag EdnValue
          :examples $ []
          :schema $ quote StructDef
        'WireEnvelopeValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion WireEnvelopeValue Tag app.schema/WirePayload
          :examples $ []
        'WireField $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion WireField String Tag
          :examples $ []
          :schema $ quote UnionDef
        'WirePayload $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion WirePayload (Tuple String String) (Map Tag app.schema/WireField)
          :examples $ []
          :schema $ quote UnionDef
        'assoc-present $ %{} 'CodeEntry
          :doc "|Write a wire field only when the Option holds a value, so absence stays a missing key."
          :code $ quote $ defn assoc-present (fields field maybe-value)
            match maybe-value
              (:some value) (assoc fields field value)
              (:none) fields
          :examples $ []
          :schema $ quote $ Fn (Map K V) K (Option V)
            -> $ Map K V
            :generics K V
        'credentials-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn credentials-to-wire (data)
            [] (:username data) (:password data)
          :examples $ []
          :schema $ quote $ Fn Credentials
            -> $ Tuple String String
        'database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def database
            Database :sessions ({}) :users ({}) :extra $ {}
          :examples $ []
          :schema $ quote Database
        'database-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn database-to-wire (db)
            let
                users-edn $ EdnValue :map $ &map:fold-kv (:users db) ({})
                  fn (acc id user)
                    assoc acc (EdnValue :string id) (user-to-wire user)
                sessions-edn $ EdnValue :map $ &map:fold-kv (:sessions db) ({})
                  fn (acc id session)
                    assoc acc (EdnValue :number id) (session-to-wire session)
              tag-map->edn $ .merge (:extra db)
                {} (:users users-edn) (:sessions sessions-edn)
          :examples $ []
          :schema $ quote $ Fn Database (-> EdnValue)
        'decode-credentials $ %{} 'CodeEntry
          :doc "|Decode the two-string legacy login List or rebuild the checked Credentials field shape from an in-memory Struct/Map during Reel replay. Existing Structs must first be converted to a Map: decode-map-as does not accept a Struct directly. No assertion or cast substitutes for field checking."
          :code $ quote $ defn decode-credentials (raw)
            match raw
              (:list items)
                if
                  = 2 $ .len items
                  Credentials :username
                    decode-edn-string $ .unwrap $ get items 0
                    , :password $ decode-edn-string $ .unwrap (get items 1)
                  raise "|Expected 2-element credentials list"
              (:map _)
                let
                    fields $ edn-tag-map raw
                  Credentials :username (decode-nullable-field fields :username decode-edn-string) :password $ decode-nullable-field fields :password decode-edn-string
              _ $ raise "|Expected credentials list or map"
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Credentials)
        'decode-database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-database (raw)
            let
                fields $ edn-tag-map raw
              Database :users (decode-nullable-field fields :users decode-users) :sessions (decode-nullable-field fields :sessions decode-sessions) :extra $ -> fields (dissoc :users) (dissoc :sessions)
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Database)
          :tests $ [] $ %{} 'TestEntry (:name |legacy-map-roundtrip-preserves-extensions)
            :code $ quote $ let
                legacy-text "|{} (:users ({} (|u1 ({} (:id |u1) (:name \"|迁移用户🐈\") (:password |digest) (:nickname \"|用户\") (:avatar nil) (:custom |retained-user))))) (:sessions ({} (1 ({} (:id 1) (:user-id |u1) (:nickname nil) (:router ({} (:name :home) (:data nil) (:router nil))) (:messages ({} (|m1 ({} (:id |m1) (:text |Hello))))) (:custom |retained-session))))) (:pages ({} (:prototype true))) (:custom |retained-root)"
                legacy $ .unwrap $ edn:parse legacy-text
                legacy-fields $ edn-tag-map legacy
                model $ decode-database legacy
                account $ .unwrap $ get (:users model) |u1
                current-session $ .unwrap $ get (:sessions model) 1
                credentials $ decode-credentials $ EdnValue :list
                  [] (EdnValue :string "|迁移用户🐈") (EdnValue :string |password031)
              let
                  wire $ database-to-wire model
                  wire-fields $ edn-tag-map wire
                assert= model $ decode-database wire
                assert= (get legacy-fields :pages) (get wire-fields :pages)
                assert= (EdnValue :string |retained-root)
                  .unwrap $ get wire-fields :custom
              assert= "|迁移用户🐈" $ :name account
              assert= None $ :avatar account
              assert= (Some |u1) (:user-id current-session)
              assert= "|迁移用户🐈" $ :username credentials
              assert= |password031 $ :password credentials
              assert= ([] "|迁移用户🐈" |password031) (credentials-to-wire credentials)
            :tags $ #{} :unit
        'decode-edn-bool $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-edn-bool (raw)
            match raw
              (:bool b) b
              _ $ raise "|Expected EDN bool"
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Bool)
        'decode-edn-number $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-edn-number (raw)
            match raw
              (:number n) n
              _ $ raise "|Expected EDN number"
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Number)
        'decode-edn-string $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-edn-string (raw)
            match raw
              (:string s) s
              _ $ raise "|Expected EDN string"
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> String)
        'decode-edn-tag $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-edn-tag (raw)
            match raw
              (:tag s) (to-tag s)
              _ $ raise "|Expected EDN tag"
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Tag)
        'decode-members $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-members (raw)
            match raw
              (:nil) ({})
              (:map entries)
                &map:fold-kv entries ({})
                  fn (acc k v)
                    assoc acc (decode-edn-number k)
                      match v
                        (:nil) None
                        (:string s) (Some s)
                        _ $ raise "|Expected member nickname string or nil"
              _ $ raise "|Expected members map"
          :examples $ []
          :schema $ quote $ Fn EdnValue
            -> $ Map Number $ Option String
        'decode-messages $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-messages (raw)
            match raw
              (:nil) ({})
              (:map entries)
                let
                    init $ assert-type ({})
                      Map String $ Map Tag String
                  &map:fold-kv entries init $ fn (acc k v)
                    let
                        msg-id $ decode-edn-string k
                        msg-fields $ edn-tag-map v
                        msg-init $ assert-type ({}) (Map Tag String)
                        msg-map $ &map:fold-kv msg-fields msg-init $ fn (m fk fv)
                          assoc m fk $ decode-edn-string fv
                      assoc acc msg-id msg-map
              _ $ raise "|Expected messages map"
          :examples $ []
          :schema $ quote $ Fn EdnValue
            -> $ Map String $ Map Tag String
        'decode-nullable-field $ %{} 'CodeEntry
          :doc "|Legacy wire/state field boundary: decode Some payloads and send missing fields to the same decoder as nil. Preserve old nil/default/error behavior; generic T is the actual decoder result, not a cast of unknown data."
          :code $ quote $ defn decode-nullable-field (fields field decoder)
            match (get fields field)
              (:some value) (decoder value)
              (:none)
                decoder $ EdnValue :nil
          :examples $ []
          :schema $ quote $ Fn (Map K EdnValue) K
            Fn EdnValue $ -> T
            -> T
            :generics K T
        'decode-operation $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-operation (kind data)
            match kind
              :session/connect $ ServerOp :session/connect
              :session/disconnect $ ServerOp :session/disconnect
              :session/remove-message $ ServerOp :session/remove-message $ match data
                (:string s) s
                _ $ decode-nullable-field (edn-tag-map data) :id decode-edn-string
              :user/log-in $ ServerOp :user/log-in $ decode-credentials data
              :user/sign-up $ ServerOp :user/sign-up $ decode-credentials data
              :user/log-out $ ServerOp :user/log-out
              :router/change $ ServerOp :router/change $ edn-tag-map data
              _ $ ServerOp :unknown kind data
          :examples $ []
          :schema $ quote $ Fn Tag EdnValue (-> ServerOp)
        'decode-optional-field $ %{} 'CodeEntry
          :doc "|Decode legacy missing/nil wire fields into typed Option, invoking the payload decoder only for present non-nil values. A nullability normalization at the legacy Map boundary, not a cast or a new fallback value."
          :code $ quote $ defn decode-optional-field (fields field decoder)
            match (get fields field)
              (:some value)
                match value
                  (:nil) None
                  _ $ Some $ decoder value
              (:none) None
          :examples $ []
          :schema $ quote $ Fn (Map K EdnValue) K
            Fn EdnValue $ -> T
            -> $ Option T
            :generics K T
          :tests $ [] $ %{} 'TestEntry (:name |legacy-absence-preserves-zero)
            :code $ quote $ do
              assert= None $ decode-optional-field ({}) :value decode-edn-number
              assert= None $ decode-optional-field
                {} $ :value $ EdnValue :nil
                , :value decode-edn-number
              assert= (Some 0)
                decode-optional-field
                  {} $ :value $ EdnValue :number 0
                  , :value decode-edn-number
              assert= (Some 7)
                decode-optional-field
                  {} $ |key $ EdnValue :number 7
                  , |key decode-edn-number
            :tags $ #{} :unit
        'decode-server-op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-server-op (raw)
            match raw
              (:string text)
                match (try-parse-cirru-edn-as text app.schema/ServerOp)
                  (:ok op) op
                  (:err msg)
                    raise $ str "|Failed to decode ServerOp: " msg
              (:list items)
                if
                  >= (.len items) 1
                  let
                      kind $ decode-edn-tag $ .unwrap (get items 0)
                      payload $ if
                        >= (.len items) 2
                        .unwrap $ get items 1
                        EdnValue :nil
                    decode-operation kind payload
                  raise "|Empty ServerOp list"
              _ $ raise "|Unsupported ServerOp EdnValue"
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> ServerOp)
        'decode-session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-session (raw)
            let
                fields $ edn-tag-map raw
                router-val $ decode-nullable-field fields :router $ fn (value)
                  hint-fn $ Fn EdnValue $ -> (Map Tag EdnValue)
                  match value
                    (:nil) ({})
                    _ $ edn-tag-map value
              Session :id (decode-nullable-field fields :id decode-edn-number) :user-id (decode-optional-field fields :user-id decode-edn-string) :nickname (decode-optional-field fields :nickname decode-edn-string) :router router-val :messages (decode-nullable-field fields :messages decode-messages) :extra $ -> fields (dissoc :id) (dissoc :user-id) (dissoc :nickname) (dissoc :router) (dissoc :messages)
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Session)
        'decode-sessions $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-sessions (raw)
            match raw
              (:nil) ({})
              (:map entries)
                &map:fold-kv entries ({})
                  fn (acc k v)
                    assoc acc (decode-edn-number k) (decode-session v)
              _ $ raise "|Expected sessions map"
          :examples $ []
          :schema $ quote $ Fn EdnValue
            -> $ Map Number Session
        'decode-user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-user (raw)
            let
                fields $ edn-tag-map raw
              User :id (decode-nullable-field fields :id decode-edn-string) :name (decode-nullable-field fields :name decode-edn-string) :password (decode-nullable-field fields :password decode-edn-string) :nickname (decode-optional-field fields :nickname decode-edn-string) :avatar (decode-optional-field fields :avatar decode-edn-string) :extra $ -> fields (dissoc :id) (dissoc :name) (dissoc :password) (dissoc :nickname) (dissoc :avatar)
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> User)
        'decode-users $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-users (raw)
            match raw
              (:nil) ({})
              (:map entries)
                &map:fold-kv entries ({})
                  fn (acc k v)
                    assoc acc (decode-edn-string k) (decode-user v)
              _ $ raise "|Expected users map"
          :examples $ []
          :schema $ quote $ Fn EdnValue
            -> $ Map String User
        'edn-tag-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn edn-tag-map (raw)
            match raw
              (:map entries)
                &map:fold-kv entries ({})
                  fn (acc k v)
                    match k
                      (:tag name)
                        assoc acc (to-tag name) v
                      _ $ raise "|Expected tag key in EDN map"
              _ $ raise "|Expected EDN map"
          :examples $ []
          :schema $ quote $ Fn EdnValue
            -> $ Map Tag EdnValue
        'session-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn session-to-wire (session)
            let
                messages-edn $ EdnValue :map $ &map:fold-kv (:messages session) ({})
                  fn (acc mid m)
                    assoc acc (EdnValue :string mid)
                      EdnValue :map $ &map:fold-kv m ({})
                        fn (m-acc fk fv)
                          assoc m-acc
                            EdnValue :tag $ .to-string fk
                            EdnValue :string fv
              tag-map->edn $ -> (:extra session)
                .merge $ {}
                  :id $ EdnValue :number $ :id session
                  :router $ tag-map->edn $ :router session
                  :messages messages-edn
                assoc-present :user-id $ .map (:user-id session)
                  fn (s)
                    hint-fn $ Fn String $ -> EdnValue
                    EdnValue :string s
                assoc-present :nickname $ .map (:nickname session)
                  fn (s)
                    hint-fn $ Fn String $ -> EdnValue
                    EdnValue :string s
          :examples $ []
          :schema $ quote $ Fn Session (-> EdnValue)
        'tag-map->edn $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn tag-map->edn (fields)
            EdnValue :map $ &map:fold-kv fields ({})
              fn (acc k v)
                assoc acc
                  EdnValue :tag $ .to-string k
                  , v
          :examples $ []
          :schema $ quote $ Fn (Map Tag EdnValue) (-> EdnValue)
        'user-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn user-to-wire (user)
            tag-map->edn $ -> (:extra user)
              .merge $ {}
                :id $ EdnValue :string $ :id user
                :name $ EdnValue :string $ :name user
                :password $ EdnValue :string $ :password user
              assoc-present :nickname $ .map (:nickname user)
                fn (s)
                  hint-fn $ Fn String $ -> EdnValue
                  EdnValue :string s
              assoc-present :avatar $ .map (:avatar user)
                fn (s)
                  hint-fn $ Fn String $ -> EdnValue
                  EdnValue :string s
          :examples $ []
          :schema $ quote $ Fn User (-> EdnValue)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.schema
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref (Map Number edn-diff/TwigVal)
        '*initial-db $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *initial-db
            if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                match
                  edn:parse $ read-file storage-file
                  (:ok raw) (schema/decode-database raw)
                  (:err msg)
                    raise $ str "|Failed to parse storage file: " msg
              do (println "|Found no data") schema/database
          :examples $ []
          :schema $ quote $ Ref schema/Database
        '*reader-reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reader-reel @*reel
          :examples $ []
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Database)
        '*reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :examples $ []
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Database)
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (action sid)
            let
                op-id $ generate-id!
                op-time $ get-timestamp $ get-time!
              when config/dev? $ println |Dispatch! (&enum:nth action 0) sid
              reset! *reel $ reel-reducer @*reel updater action sid op-id op-time config/dev?
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/ServerOp Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-backup-path! ()
            let
                now $ extract-time $ get-time!
              join-path calcit-dirname |backups
                str $ .unwrap $ get now :month
                str
                  .unwrap $ get now :day
                  , |-snapshot.cirru
          :examples $ []
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            let
                default-port $ :port config/site
                port $ .unwrap-or
                  .map (get-env |port)
                    fn (text)
                      hint-fn $ Fn String $ -> Number
                      .unwrap-or (parse-float text) default-port
                  , default-port
              run-server! port
              println $ str "|Server started on port:" port
            ; "|init it before doing multi-threading"
            identity @*reader-reel
            calcit.std.time/set-interval! 200 $ fn () $ render-loop!
            calcit.std.time/set-interval! 600000 $ fn () $ persist-db!
            on-control-c on-exit!
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-client-message! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-client-message! (sid msg)
            match (edn:parse msg)
              (:err err) (println "|failed to parse client message:" err)
              (:ok parsed)
                let
                    action $ schema/edn-tag-map parsed
                  match (get action :kind)
                    (:none) (println "|unknown action:" action)
                    (:some kind)
                      match kind
                        (:tag kind-str)
                          if (= kind-str |op)
                            let
                                op $ schema/decode-nullable-field action :op schema/decode-edn-tag
                              if (= op :effect/persist) (persist-db!)
                                dispatch!
                                  schema/decode-nullable-field action :data $ fn (data)
                                    hint-fn $ Fn EdnValue $ -> schema/ServerOp
                                    schema/decode-operation op data
                                  , sid
                            println "|unknown action:" action
                        _ $ println "|unknown action:" action
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number String (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'persist-db! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-db! ()
            let
                cleaned $ struct-with (:db @*reel)
                  :sessions $ {}
                file-content $ .to-edn $ schema/database-to-wire cleaned
                storage-path storage-file
                backup-path $ get-backup-path!
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (println "|Code updated..")
            if (not config/dev?) (raise "|reloading only happens in dev mode")
            reset! *reel $ refresh-reel @*reel @*initial-db replay-updater
            sync-clients! @*reader-reel
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'replay-updater $ %{} 'CodeEntry
          :doc "|Reel stores heterogeneous historical record cells. Decode real session/id/time types at replay instead of claiming updater accepts arbitrary values or preserves an unrelated generic Db."
          :code $ quote $ defn replay-updater (db op sid op-id op-time)
            updater db (schema/decode-server-op op) (schema/decode-edn-number sid) (schema/decode-edn-string op-id) (schema/decode-edn-number op-time)
          :examples $ []
          :schema $ quote $ Fn schema/Database EdnValue EdnValue EdnValue EdnValue (-> schema/Database) (:features :io)
        'run-server! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn run-server! (port)
            wss-serve!
              {} $ :port port
              fn (event)
                hint-fn $ Fn wss.core/WssEvent $ -> Unit
                match event
                  (:connect sid)
                    do
                      dispatch! (schema/ServerOp :session/connect) sid
                      println "|New client."
                  (:message sid msg) (on-client-message! sid msg)
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (schema/ServerOp :session/disconnect) sid
                  _ $ println "|unknown data:" event
                , &unit
          :examples $ []
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def storage-file
            if (empty? calcit-dirname)
              str calcit-dirname $ :storage-file config/site
              str calcit-dirname |/ $ :storage-file config/site
          :examples $ []
          :schema $ quote String
        'sync-clients! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sync-clients! (reel)
            let
                reel-length $ .len $ :records reel
              wss-each! $ fn (sid)
                hint-fn $ Fn Number $ -> Unit
                let
                    db $ :db reel
                    session $ get (:sessions db) sid
                    new-store $ twig-container db session reel-length
                  match
                    edn-diff/edn->twig-val $ schema/tag-map->edn new-store
                    (:err err) (eprintln "|Failed to convert twig to TwigVal:" err)
                    (:ok new-twig)
                      match
                        edn-diff/diff-client-twig (get @*client-caches sid) new-twig
                        (:none) &unit
                        (:some payload)
                          do (wss-send! sid payload) (swap! *client-caches assoc sid new-twig) &unit
                , &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Database) (-> Unit) (:features :io :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.server
          :require (app.schema :as schema)
            app.updater :refer $ updater
            cumulo-reel.core :refer $ reel-reducer refresh-reel
            app.config :as config
            app.twig.container :refer $ twig-container
            recollect.edn-diff :as edn-diff
            wss.core :refer $ wss-serve! wss-send! wss-each!
            app.$meta :refer $ calcit-dirname
            calcit.std.fs :refer $ path-exists? check-write-file!
            calcit.std.date :refer $ Date get-time! get-timestamp extract-time
            calcit.std.path :refer $ join-path
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'twig-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-container (db maybe-session reel-length)
            let
                raw-session $ match maybe-session
                  (:none)
                    EdnValue :map $ {}
                  (:some session) (app.schema/session-to-wire session)
                base-data $ {}
                  :logged-in? $ EdnValue :bool false
                  :session raw-session
                  :reel-length $ EdnValue :number reel-length
              match maybe-session
                (:none) base-data
                (:some session)
                  match (:user-id session)
                    (:none) base-data
                    (:some uid)
                      let
                          router $ :router session
                          route-name $ app.schema/decode-optional-field router :name app.schema/decode-edn-tag
                          route-data $ match route-name
                            (:none)
                              EdnValue :map $ {}
                            (:some name)
                              match name
                                :home $ .unwrap-or
                                  get (:extra db) :pages
                                  EdnValue :map $ {}
                                :profile $ let
                                    init-m $ assert-type ({}) (Map EdnValue EdnValue)
                                  EdnValue :map $ &map:fold-kv
                                    twig-members (:sessions db) (:users db)
                                    , init-m $ fn (acc sid nickname)
                                      assoc acc (EdnValue :number sid)
                                        EdnValue :string $ .unwrap-or nickname |
                                _ $ EdnValue :map $ {}
                          user $ match
                            get (:users db) uid
                            (:none)
                              EdnValue :map $ {}
                            (:some found) (twig-user found)
                        .merge base-data $ {}
                          :logged-in? $ EdnValue :bool true
                          :user user
                          :router $ app.schema/tag-map->edn $ assoc router :data route-data
                          :count $ EdnValue :number $ .len (:sessions db)
                          :color $ EdnValue :string $ rand-hex-color!
          :examples $ []
          :schema $ quote $ Fn app.schema/Database (Option app.schema/Session) Number
            -> $ Map Tag EdnValue
            :features :js-ffi
        'twig-members $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-members (sessions users)
            filter-map-kv sessions $ fn (sid session)
              MapEntryDecision :keep sid $ match (:user-id session)
                (:none) None
                (:some uid)
                  match (get users uid)
                    (:none) None
                    (:some user)
                      Some $ :name user
          :examples $ []
          :schema $ quote $ Fn (Map Number app.schema/Session) (Map String app.schema/User)
            -> $ Map Number $ Option String
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.container
          :require
            app.twig.user :refer $ twig-user
            calcit.std.rand :refer $ rand-hex-color!
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-user (user)
            app.schema/tag-map->edn $ dissoc
              app.schema/edn-tag-map $ app.schema/user-to-wire user
              , :password
          :examples $ []
          :schema $ quote $ Fn app.schema/User (-> EdnValue)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.user (:require)
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (:session/connect) (session/connect db sid)
              (:session/disconnect) (session/disconnect db sid)
              (:session/remove-message id) (session/remove-message db id sid)
              (:user/log-in credentials) (user/log-in db credentials sid op-id)
              (:user/sign-up credentials) (user/sign-up db credentials sid op-id)
              (:user/log-out) (user/log-out db sid)
              (:router/change route) (router/change db route sid)
              (:unknown kind data)
                do (eprintln |Unknown-op: kind) db
          :examples $ []
          :schema $ quote $ Fn schema/Database schema/ServerOp Number String Number (-> schema/Database) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |account-session-and-wire-lifecycle)
            :code $ quote $ do
              let
                  db0 schema/database
                  db1 $ updater db0 (schema/ServerOp :session/connect) 1 |connect 0
                  creds $ schema/decode-credentials $ EdnValue :list
                    [] (EdnValue :string "|迁移用户🐈") (EdnValue :string |secret031)
                  db2 $ updater db1 (schema/ServerOp :user/sign-up creds) 1 |u1 1
                  user $ .unwrap $ get (:users db2) |u1
                  session $ .unwrap $ get (:sessions db2) 1
                  duplicate $ updater db2 (schema/ServerOp :user/sign-up creds) 1 |duplicate 2
                  duplicate-session $ .unwrap $ get (:sessions duplicate) 1
                  duplicate-message $ .unwrap $ get (:messages duplicate-session) |duplicate
                  logged-out $ updater duplicate (schema/ServerOp :user/log-out) 1 |logout 3
                  wrong $ updater logged-out
                    schema/ServerOp :user/log-in $ schema/Credentials :username "|迁移用户🐈" :password |wrong
                    , 1 |bad-password 4
                  wrong-session $ .unwrap $ get (:sessions wrong) 1
                  correct $ updater wrong (schema/ServerOp :user/log-in creds) 1 |login 5
                  profile $ updater correct
                    schema/ServerOp :router/change $ {} $ :name (EdnValue :tag |profile)
                    , 1 |route 6
                  removed $ updater profile (schema/ServerOp :session/remove-message |bad-password) 1 |remove 7
                  final-session $ .unwrap $ get (:sessions removed) 1
                  view $ app.twig.container/twig-container removed (Some final-session) 0
                  view-user $ schema/decode-nullable-field view :user schema/edn-tag-map
                  disconnected $ updater removed (schema/ServerOp :session/disconnect) 1 |disconnect 8
                assert= 1 $ .len $ :users db2
                assert= "|迁移用户🐈" $ :name user
                assert= true $ not= |secret031 $ :password user
                assert= (Some |u1) (:user-id session)
                assert= (Some "|Name is taken: 迁移用户🐈") (get duplicate-message :text)
                assert= None $ :user-id $ .unwrap
                  get (:sessions logged-out) 1
                assert= None $ :user-id wrong-session
                assert= true $ contains? (:messages wrong-session) |bad-password
                assert= (Some |u1) (:user-id final-session)
                assert=
                  Some $ EdnValue :tag |profile
                  get (:router final-session) :name
                assert= false $ contains? (:messages final-session) |bad-password
                assert= false $ contains? view-user :password
                assert= true $ schema/decode-nullable-field view :logged-in? schema/decode-edn-bool
                assert= 0 $ .len $ :sessions disconnected
                assert= 1 $ .len $ :users disconnected
              let
                  base schema/database
                  empty-reel $ cumulo-reel.core/ReelState :base base :db base :records ([]) :merged? false
                  connected $ cumulo-reel.core/reel-reducer empty-reel updater (schema/ServerOp :session/connect) 1 |c1 0 true
                  signed $ cumulo-reel.core/reel-reducer connected updater
                    schema/ServerOp :user/sign-up $ schema/Credentials :username |Replay031 :password |fixture-secret
                    , 1 |replay-user 1 true
                  restored $ cumulo-reel.core/refresh-reel signed base app.server/replay-updater
                assert= 2 $ .len $ :records signed
                assert=
                  schema/database-to-wire $ :db signed
                  schema/database-to-wire $ :db restored
                assert=
                  schema/ServerOp :unknown :unknown $ EdnValue :string |legacy
                  schema/decode-server-op $ EdnValue :list $ [] (EdnValue :tag |unknown) (EdnValue :string |legacy)
            :tags $ #{} :native :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater
          :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.schema :as schema)
            respo-message.updater :refer $ update-messages
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn change (db route sid)
            let
                session $ .unwrap $ get (:sessions db) sid
              app.updater.session/put-session db sid $ struct-with session $ :router route
          :examples $ []
          :schema $ quote $ Fn app.schema/Database (Map Tag EdnValue) Number (-> app.schema/Database)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'add-message $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn add-message (session id text)
            struct-with session $ :messages $ assoc (:messages session) id
              {} (:id id) (:text text)
          :examples $ []
          :schema $ quote $ Fn schema/Session String String (-> schema/Session)
        'connect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect (db sid)
            put-session db sid $ app.schema/Session :id sid :user-id None :nickname None :router
              {}
                :name $ EdnValue :tag |home
                :data $ EdnValue :nil
                :router $ EdnValue :nil
              , :messages ({}) :extra $ {}
          :examples $ []
          :schema $ quote $ Fn schema/Database Number (-> schema/Database)
        'disconnect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn disconnect (db sid)
            struct-with db $ :sessions $ dissoc (:sessions db) sid
          :examples $ []
          :schema $ quote $ Fn schema/Database Number (-> schema/Database)
        'put-session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn put-session (db sid session)
            struct-with db $ :sessions $ assoc (:sessions db) sid session
          :examples $ []
          :schema $ quote $ Fn schema/Database Number schema/Session (-> schema/Database)
        'remove-message $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-message (db id sid)
            let
                session $ .unwrap $ get (:sessions db) sid
              put-session db sid $ struct-with session $ :messages
                dissoc (:messages session) id
          :examples $ []
          :schema $ quote $ Fn schema/Database String Number (-> schema/Database)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.session
          :require $ app.schema :as schema
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'log-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-in (db credentials sid op-id)
            let
                username $ :username credentials
                maybe-user $ find
                  .to-list $ distinct-values $ :users db
                  fn (user)
                    hint-fn $ Fn app.schema/User $ -> Bool
                    matches-username? user username
                session $ .unwrap $ get (:sessions db) sid
              match maybe-user
                (:some user)
                  if
                    =
                      md5 $ :password credentials
                      :password user
                    app.updater.session/put-session db sid $ struct-with session $ :user-id
                      Some $ :id user
                    app.updater.session/put-session db sid $ app.updater.session/add-message session op-id $ str "|Wrong password for " username
                (:none)
                  app.updater.session/put-session db sid $ app.updater.session/add-message session op-id $ str "|No user named: " username
          :examples $ []
          :schema $ quote $ Fn app.schema/Database app.schema/Credentials Number String (-> app.schema/Database) (:features :js-ffi)
        'log-out $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-out (db sid)
            let
                session $ .unwrap $ get (:sessions db) sid
              app.updater.session/put-session db sid $ struct-with session $ :user-id None
          :examples $ []
          :schema $ quote $ Fn app.schema/Database Number (-> app.schema/Database)
        'matches-username? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn matches-username? (user username)
            = username $ :name user
          :examples $ []
          :schema $ quote $ Fn app.schema/User String (-> Bool)
        'sign-up $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sign-up (db credentials sid op-id)
            let
                username $ :username credentials
                maybe-user $ find
                  .to-list $ distinct-values $ :users db
                  fn (user)
                    hint-fn $ Fn app.schema/User $ -> Bool
                    matches-username? user username
                session $ .unwrap $ get (:sessions db) sid
              match maybe-user
                (:some existing)
                  app.updater.session/put-session db sid $ app.updater.session/add-message session op-id $ str "|Name is taken: " username
                (:none)
                  let
                      user $ app.schema/User :id op-id :name username :nickname (Some username) :password
                        md5 $ :password credentials
                        , :avatar None :extra $ {}
                      next-db $ struct-with db $ :users
                        assoc (:users db) op-id user
                    app.updater.session/put-session next-db sid $ struct-with session $ :user-id (Some op-id)
          :examples $ []
          :schema $ quote $ Fn app.schema/Database app.schema/Credentials Number String (-> app.schema/Database) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.user
          :require
            cumulo-util.core :refer $ find-first
            calcit.std.hash :refer $ md5
    'app.wasi-host $ %{} 'FileEntry
      :defs $ {}
        '*ctrl-c-task $ %{} 'CodeEntry (:doc "|Signal listener task handle")
          :code $ quote $ defref *ctrl-c-task
            assert-type None $ Option FfiTask
          :examples $ []
          :schema $ quote $ Ref (Option FfiTask)
        '*host-task $ %{} 'CodeEntry (:doc "|Running WASI realtime host task handle")
          :code $ quote $ defref *host-task
            assert-type None $ Option FfiTask
          :examples $ []
          :schema $ quote $ Ref (Option FfiTask)
        'env-port $ %{} 'CodeEntry
          :doc "|Read TCP listen port from PORT or port environment variable"
          :code $ quote $ defn env-port (default-port)
            match (get-env |PORT)
              (:some raw)
                .unwrap-or (parse-float raw) default-port
              (:none)
                match (get-env |port)
                  (:some raw)
                    .unwrap-or (parse-float raw) default-port
                  (:none) default-port
          :examples $ []
          :schema $ quote $ Fn Number (-> Number) (:features :io)
        'env-str $ %{} 'CodeEntry (:doc "|Read environment variable string with fallback")
          :code $ quote $ defn env-str (name default-val)
            .unwrap-or (get-env name) default-val
          :examples $ []
          :schema $ quote $ Fn String String (-> String) (:features :io)
        'main! $ %{} 'CodeEntry
          :doc "|Start Doctalk WASI realtime component server via calcit-wss"
          :code $ quote $ defn main! ()
            let
                component-path $ env-str |DOCTALK_COMPONENT |.calcit/wasi-out/program.wasm
                storage-path $ env-str |DOCTALK_STORAGE |doctalk.cirru
                host $ env-str |HOST |127.0.0.1
                port $ env-port 15021
                cfg $ RealtimeHostConfig :component-path component-path :storage-path (Some storage-path) :host host :port port :max-memory-bytes 16777216
                task $ wss-serve-realtime-component! cfg $ fn (event)
                  match event
                    (:listening ws-url health-url) (println "|Doctalk WASI host listening on" ws-url health-url |storage: storage-path)
                    (:snapshot-saved count) (println "|Doctalk snapshot saved:" count)
                    (:error msg)
                      do
                        match (deref *ctrl-c-task)
                          (:some ct) (.cancel-with! ct :host-error)
                          (:none) &unit
                        raise msg
                ctrl-task $ on-ctrl-c! on-exit!
              reset! *host-task $ Some task
              reset! *ctrl-c-task $ Some ctrl-task
              , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'on-exit! $ %{} 'CodeEntry (:doc "|Gracefully cancel WASI host on Ctrl-C")
          :code $ quote $ defn on-exit! ()
            match (deref *host-task)
              (:some t) (.cancel-with! t :ctrl-c)
              (:none) &unit
            match (deref *ctrl-c-task)
              (:some ct) (.cancel-with! ct :ctrl-c)
              (:none) &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc "|Reload hook stub")
          :code $ quote $ defn reload! () &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry
        :doc "|Pure Calcit host launcher for Doctalk calcit:realtime@0.1.0 WASI component via wss.wasi"
        :code $ quote $ ns app.wasi-host
          :require (app.config :as config)
            calcit.std.process :refer $ on-ctrl-c!
            wss.wasi :refer $ wss-serve-realtime-component! RealtimeHostConfig
    'app.wasi-model $ %{} 'FileEntry
      :defs $ {}
        'ApplyOutcome $ %{} 'CodeEntry
          :doc "|Result of applying one operation to DoctalkDb, flagging whether persisted storage changed"
          :code $ quote $ defstruct ApplyOutcome (:db app.wasi-model/DoctalkDb) (:dirty Bool)
          :examples $ []
          :schema $ quote StructDef
        'DoctalkDb $ %{} 'CodeEntry
          :doc "|Closed root application database state for Doctalk"
          :code $ quote $ defstruct DoctalkDb
            :sessions $ Map Number cumulo-reel.realtime/SessionRecord
            :users $ Map String cumulo-reel.realtime/UserRecord
            :pages $ Map String String
          :examples $ []
          :schema $ quote StructDef
        'WireOp $ %{} 'CodeEntry
          :doc "|Closed client wire operation matching Doctalk ws-edn protocol"
          :code $ quote $ defenum WireOp (:session/remove-message String) (:user/log-in String String) (:user/sign-up String String) (:user/log-out) (:router/change cumulo-reel.realtime/RouterState)
          :examples $ []
          :schema $ quote EnumDef
        'apply-connect $ %{} 'CodeEntry (:doc "|Register a new session in DoctalkDb")
          :code $ quote $ defn apply-connect (db sid)
            ApplyOutcome :db
              assoc db :sessions $ assoc (:sessions db) sid $ cr/empty-session sid
              , :dirty false
          :examples $ []
          :schema $ quote $ Fn DoctalkDb Number (-> ApplyOutcome)
        'apply-disconnect $ %{} 'CodeEntry (:doc "|Remove a closed session from DoctalkDb")
          :code $ quote $ defn apply-disconnect (db sid)
            ApplyOutcome :db
              assoc db :sessions $ dissoc (:sessions db) sid
              , :dirty false
          :examples $ []
          :schema $ quote $ Fn DoctalkDb Number (-> ApplyOutcome)
        'apply-session-remove-message $ %{} 'CodeEntry (:doc "|Dismiss a feedback message from session")
          :code $ quote $ defn apply-session-remove-message (db mid sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ assoc sess :messages $ dissoc (:messages sess) mid
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :examples $ []
          :schema $ quote $ Fn DoctalkDb String Number (-> ApplyOutcome)
        'apply-user-log-in $ %{} 'CodeEntry
          :doc "|Authenticate session against stored user and calcit.std.pure/md5 password digest"
          :code $ quote $ defn apply-user-log-in (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ match
                  cr/find-user-by-name (:users db) username
                  (:none)
                    assoc sess :messages $ assoc (:messages sess) op-id $ cr/MessageRecord :id op-id :text (&str:concat "|No user named: " username)
                  (:some user)
                    if
                      &= (std-pure/md5 password) (:password user)
                      assoc sess :user-id $ Some $ :id user
                      assoc sess :messages $ assoc (:messages sess) op-id $ cr/MessageRecord :id op-id :text (&str:concat "|Wrong password for " username)
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :examples $ []
          :schema $ quote $ Fn DoctalkDb String String Number String (-> ApplyOutcome)
        'apply-user-log-out $ %{} 'CodeEntry (:doc "|Clear authenticated user on session")
          :code $ quote $ defn apply-user-log-out (db sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ assoc sess :user-id None
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :examples $ []
          :schema $ quote $ Fn DoctalkDb Number (-> ApplyOutcome)
        'apply-user-sign-up $ %{} 'CodeEntry
          :doc "|Register a new user with calcit.std.pure/md5 digest"
          :code $ quote $ defn apply-user-sign-up (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
              match
                cr/find-user-by-name (:users db) username
                (:some _)
                  let
                      next-sess $ assoc sess :messages $ assoc (:messages sess) op-id
                        cr/MessageRecord :id op-id :text $ &str:concat "|Name is taken: " username
                    ApplyOutcome :db
                      assoc db :sessions $ assoc (:sessions db) sid next-sess
                      , :dirty false
                (:none)
                  let
                      new-user $ cr/UserRecord :id op-id :name username :nickname (Some username) :avatar None :password $ std-pure/md5 password
                      next-sess $ assoc sess :user-id $ Some op-id
                      next-sessions $ assoc (:sessions db) sid next-sess
                      next-users $ assoc (:users db) op-id new-user
                      next-db $ DoctalkDb :sessions next-sessions :users next-users :pages $ :pages db
                    ApplyOutcome :db next-db :dirty true
          :examples $ []
          :schema $ quote $ Fn DoctalkDb String String Number String (-> ApplyOutcome)
        'apply-wire-op $ %{} 'CodeEntry
          :doc "|Apply closed WireOp to DoctalkDb returning ApplyOutcome"
          :code $ quote $ defn apply-wire-op (db op sid op-id _op-time)
            match op
              (:session/remove-message id) (apply-session-remove-message db id sid)
              (:user/log-in username password) (apply-user-log-in db username password sid op-id)
              (:user/sign-up username password) (apply-user-sign-up db username password sid op-id)
              (:user/log-out) (apply-user-log-out db sid)
              (:router/change router)
                let
                    sess $ .unwrap-or
                      &map:get (:sessions db) sid
                      cr/empty-session sid
                    next-sess $ assoc sess :router router
                  ApplyOutcome :db
                    assoc db :sessions $ assoc (:sessions db) sid next-sess
                    , :dirty false
          :examples $ []
          :schema $ quote $ Fn DoctalkDb WireOp Number String Number (-> ApplyOutcome)
        'apply-wire-op-db $ %{} 'CodeEntry
          :doc "|Pure DoctalkDb reducer adapter compatible with cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defn apply-wire-op-db (db op sid op-id op-time)
            :db $ apply-wire-op db op sid op-id op-time
          :examples $ []
          :schema $ quote $ Fn DoctalkDb WireOp Number String Number (-> DoctalkDb)
        'empty-db $ %{} 'CodeEntry (:doc "|Construct empty DoctalkDb")
          :code $ quote $ defn empty-db ()
            DoctalkDb :sessions ({}) :users ({}) :pages $ {}
          :examples $ []
          :schema $ quote $ Fn (-> DoctalkDb)
        'fmt-db-snapshot $ %{} 'CodeEntry
          :doc "|Format DoctalkDb users and pages into doctalk.cirru compatible Cirru EDN"
          :code $ quote $ defn fmt-db-snapshot (db)
            let
                user-entries $ &map:fold-kv (:users db) ([])
                  fn (acc uid u)
                    append acc $ &str:concat "|(" $ &str:concat (cirru/fmt-str uid)
                      &str:concat "| " $ &str:concat (fmt-user-record u) "|)"
                users-body $ if
                  &= (&list:count user-entries) 0
                  , "|({})" $ &str:concat "|({} "
                    &str:concat (cirru/join-spaces user-entries) "|)"
              cirru/cat $ [] "|{} (:sessions ({})) (:users " users-body "|) (:pages "
                fmt-pages-map $ :pages db
                , "|)\n"
          :examples $ []
          :schema $ quote $ Fn DoctalkDb (-> String)
        'fmt-pages-map $ %{} 'CodeEntry
          :doc "|Format Map String String pages as plain {} Cirru EDN map"
          :code $ quote $ defn fmt-pages-map (m)
            let
                entries $ &map:fold-kv m ([])
                  fn (acc k v)
                    append acc $ &str:concat "|(" $ &str:concat (cirru/fmt-str k)
                      &str:concat "| " $ &str:concat (cirru/fmt-str v) "|)"
              if
                &= (&list:count entries) 0
                , "|({})" $ &str:concat "|({} " $ &str:concat (cirru/join-spaces entries) "|)"
          :examples $ []
          :schema $ quote $ Fn (Map String String) (-> String)
        'fmt-user-record $ %{} 'CodeEntry
          :doc "|Format UserRecord as plain {} Cirru EDN map for persistence"
          :code $ quote $ defn fmt-user-record (u)
            cirru/cat $ [] "|({} (:id "
              cirru/fmt-str $ :id u
              , "|) (:name "
                cirru/fmt-str $ :name u
                , "|) (:nickname "
                  cirru/fmt-opt-str $ :nickname u
                  , "|) (:avatar "
                    cirru/fmt-opt-str $ :avatar u
                    , "|) (:password "
                      cirru/fmt-str $ :password u
                      , "|))"
          :examples $ []
          :schema $ quote $ Fn cr/UserRecord (-> String)
        'parse-credentials-pair $ %{} 'CodeEntry
          :doc "|Decode [username password] pair from EdnDoc index"
          :code $ quote $ defn parse-credentials-pair (doc idx)
            match (cirru/as-vec doc idx)
              (:err msg) (Result :err msg)
              (:ok xs)
                if
                  &< (&list:count xs) 2
                  Result :err "|Credentials list requires username and password"
                  match
                    cirru/as-string doc $ &list:nth xs 0
                    (:err msg) (Result :err msg)
                    (:ok u)
                      match
                        cirru/as-string doc $ &list:nth xs 1
                        (:err msg) (Result :err msg)
                        (:ok p)
                          Result :ok $ cr/CredentialsPair :username u :password p
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result cr/CredentialsPair String
        'parse-db-snapshot $ %{} 'CodeEntry
          :doc "|Parse doctalk.cirru Cirru EDN text into closed DoctalkDb"
          :code $ quote $ defn parse-db-snapshot (raw)
            if
              &= (trim raw) |
              Result :ok $ empty-db
              match (cirru/parse-cirru-edn-doc raw)
                (:err msg) (Result :err msg)
                (:ok doc)
                  let
                      users? $ match
                        cirru/map-get-tag doc (:root doc) |users
                        (:none)
                          Result :ok $ {}
                        (:some users-idx)
                          match (cirru/map-pairs doc users-idx)
                            (:err msg) (Result :err msg)
                            (:ok pairs)
                              parse-users-loop doc pairs 0 (&list:count pairs) ({})
                      pages? $ match
                        cirru/map-get-tag doc (:root doc) |pages
                        (:none)
                          Result :ok $ {}
                        (:some pages-idx)
                          match (cirru/map-pairs doc pages-idx)
                            (:err msg) (Result :err msg)
                            (:ok pairs)
                              parse-pages-loop doc pairs 0 (&list:count pairs) ({})
                    match users?
                      (:err msg) (Result :err msg)
                      (:ok users)
                        match pages?
                          (:err msg) (Result :err msg)
                          (:ok pages)
                            Result :ok $ DoctalkDb :sessions ({}) :users users :pages pages
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result DoctalkDb String
          :tests $ [] $ %{} 'TestEntry (:name |roundtrips-users-and-pages)
            :code $ quote $ let
                user $ cumulo-reel.realtime/UserRecord :id |u1 :name |alice :nickname (Some |Alice) :avatar None :password $ calcit.std.pure/md5 |secret
                empty-sess $ {}
                users $ {} $ |u1 user
                pages $ {} $ |doc-1 "|Hello Doctalk"
                db $ app.wasi-model/DoctalkDb :sessions empty-sess :users users :pages pages
                txt $ app.wasi-model/fmt-db-snapshot db
                restored $ .unwrap $ app.wasi-model/parse-db-snapshot txt
              assert=
                &map:count $ :users restored
                , 1
              assert= (Some "|Hello Doctalk")
                &map:get (:pages restored) |doc-1
        'parse-pages-loop $ %{} 'CodeEntry
          :doc "|Decode Map String String pages from doctalk.cirru"
          :code $ quote $ defn parse-pages-loop (doc pairs idx len acc)
            if (&>= idx len) (Result :ok acc)
              let
                  pair $ &list:nth pairs idx
                match
                  cirru/as-string doc $ :key pair
                  (:err msg) (Result :err msg)
                  (:ok k)
                    match
                      cirru/as-string doc $ :val pair
                      (:err msg) (Result :err msg)
                      (:ok v)
                        recur doc pairs (&+ idx 1) len $ assoc acc k v
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String String)
            -> $ Result (Map String String) String
        'parse-reel-op $ %{} 'CodeEntry
          :doc "|Parse ws-edn Cirru EDN string into cumulo-reel.core/ReelOp WireOp"
          :code $ quote $ defn parse-reel-op (wire-edn)
            match (cirru/parse-cirru-edn-doc wire-edn)
              (:err msg) (Result :err msg)
              (:ok doc)
                match
                  cirru/as-tuple doc $ :root doc
                  (:err msg) (Result :err msg)
                  (:ok items)
                    if
                      &< (&list:count items) 1
                      Result :err "|Wire operation tuple requires tag"
                      match
                        cirru/as-tag doc $ &list:nth items 0
                        (:err msg) (Result :err msg)
                        (:ok tag)
                          cond
                              &= tag |reel/reset
                              Result :ok $ cumulo-reel.core/ReelOp :reset
                            (&= tag |reel/merge)
                              Result :ok $ cumulo-reel.core/ReelOp :merge
                            true $ match (parse-wire-op-doc doc items tag)
                              (:err msg) (Result :err msg)
                              (:ok op)
                                Result :ok $ cumulo-reel.core/ReelOp :domain op
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result (cumulo-reel.core/ReelOp WireOp) String
        'parse-router-state $ %{} 'CodeEntry (:doc "|Decode RouterState from ws-edn map payload")
          :code $ quote $ defn parse-router-state (doc idx)
            let
                rname $ match (cirru/map-get-tag doc idx |name)
                  (:none) :home
                  (:some ni)
                    match (cirru/node-at doc ni)
                      (:tag t) (route-str->tag t)
                      _ :home
                rdata? $ match (cirru/map-get-tag doc idx |data)
                  (:none) (Result :ok None)
                  (:some di)
                    match (cirru/node-at doc di)
                      (:nil) (Result :ok None)
                      (:string s)
                        Result :ok $ Some s
                      _ $ Result :ok None
                rtitle? $ match (cirru/map-get-tag doc idx |title)
                  (:none) (Result :ok None)
                  (:some ti) (cirru/as-opt-string doc ti)
              match rdata?
                (:err msg) (Result :err msg)
                (:ok rd)
                  match rtitle?
                    (:err msg) (Result :err msg)
                    (:ok rt)
                      Result :ok $ cr/RouterState :name rname :data rd :title rt
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result cr/RouterState String
        'parse-user-record $ %{} 'CodeEntry (:doc "|Decode persisted UserRecord from doctalk.cirru")
          :code $ quote $ defn parse-user-record (doc fallback-id idx)
            let
                uid $ match (cirru/map-get-tag doc idx |id)
                  (:some i)
                    match (cirru/as-opt-string doc i)
                      (:ok opt) opt
                      (:err _) None
                  (:none) None
                name? $ match (cirru/map-get-tag doc idx |name)
                  (:some i) (cirru/as-string doc i)
                  (:none) (Result :err "|User missing :name")
                nick $ match (cirru/map-get-tag doc idx |nickname)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) None
                  (:none) None
                avatar? $ match (cirru/map-get-tag doc idx |avatar)
                  (:some i) (cirru/as-opt-string doc i)
                  (:none) (Result :ok None)
                pwd? $ match (cirru/map-get-tag doc idx |password)
                  (:some i) (cirru/as-string doc i)
                  (:none) (Result :err "|User missing :password")
              match name?
                (:err msg) (Result :err msg)
                (:ok uname)
                  match pwd?
                    (:err msg) (Result :err msg)
                    (:ok pwd)
                      match avatar?
                        (:err msg) (Result :err msg)
                        (:ok av)
                          Result :ok $ cr/UserRecord :id (.unwrap-or uid fallback-id) :name uname :nickname nick :avatar av :password pwd
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc String Number
            -> $ Result cr/UserRecord String
        'parse-users-loop $ %{} 'CodeEntry
          :doc "|Decode Map String UserRecord entries from doctalk.cirru"
          :code $ quote $ defn parse-users-loop (doc pairs idx len acc)
            if (&>= idx len) (Result :ok acc)
              let
                  pair $ &list:nth pairs idx
                match
                  cirru/as-string doc $ :key pair
                  (:err msg) (Result :err msg)
                  (:ok k)
                    match
                      parse-user-record doc k $ :val pair
                      (:err msg) (Result :err msg)
                      (:ok u)
                        recur doc pairs (&+ idx 1) len $ assoc acc k u
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String cr/UserRecord)
            -> $ Result (Map String cr/UserRecord) String
        'parse-wire-op-doc $ %{} 'CodeEntry (:doc "|Decode parsed wire tuple into closed WireOp")
          :code $ quote $ defn parse-wire-op-doc (doc items tag)
            if
              &< (&list:count items) 2
              cond
                  &= tag |user/log-out
                  Result :ok $ WireOp :user/log-out
                true $ Result :err "|Wire operation tuple requires tag and payload"
              let
                  payload-idx $ &list:nth items 1
                cond
                    &= tag |user/log-in
                    match (parse-credentials-pair doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok creds)
                        Result :ok $ WireOp :user/log-in (:username creds) (:password creds)
                  (&= tag |user/sign-up)
                    match (parse-credentials-pair doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok creds)
                        Result :ok $ WireOp :user/sign-up (:username creds) (:password creds)
                  (&= tag |user/log-out)
                    Result :ok $ WireOp :user/log-out
                  (&= tag |router/change)
                    match (parse-router-state doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok r)
                        Result :ok $ WireOp :router/change r
                  (&= tag |session/remove-message)
                    match (cirru/node-at doc payload-idx)
                      (:string s)
                        Result :ok $ WireOp :session/remove-message s
                      (:map _)
                        match (cirru/map-get-tag doc payload-idx |id)
                          (:none) (Result :err "|session/remove-message missing :id")
                          (:some i)
                            match (cirru/as-string doc i)
                              (:err msg) (Result :err msg)
                              (:ok mid)
                                Result :ok $ WireOp :session/remove-message mid
                      _ $ Result :err "|Expected string or map with :id for :session/remove-message"
                  true $ Result :err $ &str:concat "|Unknown Doctalk wire operation: " tag
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc (List Number) String
            -> $ Result WireOp String
        'project-client-twig $ %{} 'CodeEntry
          :doc "|Project closed TwigVal view for a session matching app.twig.container/twig-container"
          :code $ quote $ defn project-client-twig (db sess reel-length now-ms)
            let
                user? $ match (:user-id sess)
                  (:none) None
                  (:some uid)
                    &map:get (:users db) uid
                logged-in? $ .some? user?
                color $ std-pure/hex-color-from-seed $ &+ now-ms (&* reel-length 65793)
                sess-count $ &map:count $ :sessions db
                user-val $ match user?
                  (:none) (edn-diff/TwigVal :nil)
                  (:some user) (cr/twig-user-view user)
                route $ :router sess
                sess-route-str $ route-tag->str $ :name route
                router-val $ match user?
                  (:none) (edn-diff/TwigVal :nil)
                  (:some _user)
                    let
                        rname $ :name route
                        route-data $ cond
                            &= rname :home
                            twig-pages-map $ :pages db
                          (&= rname :profile)
                            cr/twig-profile-map $ cr/project-members (:sessions db) (:users db)
                          true $ edn-diff/TwigVal :map $ []
                      edn-diff/TwigVal :map $ []
                        edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ route-tag->str rname
                        edn-diff/twig-entry-tag |title $ edn-diff/twig-opt-str $ :title route
                        edn-diff/twig-entry-tag |data route-data
                        edn-diff/twig-entry-tag |router $ edn-diff/TwigVal :nil
              edn-diff/TwigVal :map $ []
                edn-diff/twig-entry-tag |logged-in? $ edn-diff/TwigVal :bool logged-in?
                edn-diff/twig-entry-tag |session $ cr/twig-session sess sess-route-str
                edn-diff/twig-entry-tag |reel-length $ edn-diff/TwigVal :number reel-length
                edn-diff/twig-entry-tag |user user-val
                edn-diff/twig-entry-tag |router router-val
                edn-diff/twig-entry-tag |count $ edn-diff/TwigVal :number sess-count
                edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string color
          :examples $ []
          :schema $ quote $ Fn DoctalkDb cr/SessionRecord Number Number (-> edn-diff/TwigVal)
        'reel-op-mutates-storage? $ %{} 'CodeEntry
          :doc "|Check whether applying ReelOp updates persisted storage fields"
          :code $ quote $ defn reel-op-mutates-storage? (db op sid)
            match op
              (:reset) false
              (:merge) false
              (:domain domain-op)
                match domain-op
                  (:user/sign-up username _)
                    .none? $ cr/find-user-by-name (:users db) username
                  _ false
          :examples $ []
          :schema $ quote $ Fn DoctalkDb (cumulo-reel.core/ReelOp WireOp) Number (-> Bool)
        'route-str->tag $ %{} 'CodeEntry
          :doc "|Map known route tag names without runtime tag interning"
          :code $ quote $ defn route-str->tag (name)
            cond
                &= name |home
                , :home
              (&= name |profile) :profile
              true :home
          :examples $ []
          :schema $ quote $ Fn String (-> Tag)
        'route-tag->str $ %{} 'CodeEntry (:doc "|Format known route Tag without reflection")
          :code $ quote $ defn route-tag->str (t)
            cond
                &= t :home
                , |home
              (&= t :profile) |profile
              true |home
          :examples $ []
          :schema $ quote $ Fn Tag (-> String)
        'twig-pages-map $ %{} 'CodeEntry (:doc "|Encode Map String String pages into TwigVal")
          :code $ quote $ defn twig-pages-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k v)
                append acc $ edn-diff/twig-entry-str k $ edn-diff/TwigVal :string v
          :examples $ []
          :schema $ quote $ Fn (Map String String) (-> edn-diff/TwigVal)
      :ns $ %{} 'NsEntry
        :doc "|Closed-type WASI domain model and TwigVal projection for Doctalk"
        :code $ quote $ ns app.wasi-model
          :require (calcit.std.cirru-edn :as cirru) (calcit.std.pure :as std-pure) (cumulo-reel.realtime :as cr) (recollect.edn-diff :as edn-diff)
    'app.wasi-server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry
          :doc "|Per-session cached TwigVal projections for incremental diffing"
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref (Map Number edn-diff/TwigVal)
        '*reel $ %{} 'CodeEntry
          :doc "|Closed typed Cumulo reel state driven by cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defref *reel
            assert-type
              reel/init-typed-reel $ model/empty-db
              reel/TypedReelState model/DoctalkDb model/WireOp Number String
          :examples $ []
          :schema $ quote $ Ref (reel/TypedReelState model/DoctalkDb model/WireOp Number String)
        'SyncAcc $ %{} 'CodeEntry
          :doc "|Pure accumulator holding updated session TwigVal caches and outbound patch frames"
          :code $ quote $ defstruct SyncAcc
            :caches $ Map Number edn-diff/TwigVal
            :frames $ List wss.realtime/OutboundFrame
          :examples $ []
          :schema $ quote StructDef
        'export-snapshot $ %{} 'CodeEntry
          :doc "|Serialize persisted database to doctalk.cirru format"
          :code $ quote $ defwasm-export export-snapshot ()
            model/fmt-db-snapshot $ :db @*reel
          :examples $ []
          :schema $ quote $ Fn (-> String) (:features :state)
        'init-state $ %{} 'CodeEntry
          :doc "|Initialize or restore server state from doctalk.cirru Cirru EDN"
          :code $ quote $ defwasm-export init-state (snapshot-edn)
            match (model/parse-db-snapshot snapshot-edn)
              (:err msg)
                Result :err $ rt/EngineError :invalid-snapshot msg
              (:ok db)
                do
                  reset! *reel $ assert-type (reel/init-typed-reel db) (reel/TypedReelState model/DoctalkDb model/WireOp Number String)
                  reset! *client-caches $ {}
                  Result :ok &unit
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result Unit rt/EngineError
            :features :state
        'main! $ %{} 'CodeEntry
          :doc "|Entry stub for native calcit check/test compatibility"
          :code $ quote $ defn main! () &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
        'on-connect $ %{} 'CodeEntry (:doc "|Handle a newly connected WebSocket session sid")
          :code $ quote $ defwasm-export on-connect (sid now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
                r @*reel
                outcome $ model/apply-connect (:db r) sid-num
                next-reel $ reel/TypedReelState :base (:base r) :db (:db outcome) :records (:records r) :merged? $ :merged? r
              reset! *reel next-reel
              let
                  frames $ sync-all-sessions! now-num
                Result :ok $ rt/StepResult :frames frames :dirty false :reel-length $ rt/to-u32
                  &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result rt/StepResult rt/EngineError
            :features :state
        'on-disconnect $ %{} 'CodeEntry
          :doc "|Handle WebSocket disconnect and notify interested sessions"
          :code $ quote $ defwasm-export on-disconnect (sid now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
                r @*reel
                outcome $ model/apply-disconnect (:db r) sid-num
                next-reel $ reel/TypedReelState :base (:base r) :db (:db outcome) :records (:records r) :merged? $ :merged? r
              reset! *reel next-reel
              swap! *client-caches dissoc sid-num
              let
                  frames $ sync-all-sessions! now-num
                Result :ok $ rt/StepResult :frames frames :dirty false :reel-length $ rt/to-u32
                  &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result rt/StepResult rt/EngineError
            :features :state
        'on-message $ %{} 'CodeEntry
          :doc "|Decode and apply one ws-edn client message via cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defwasm-export on-message (sid payload op-id now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
              match (model/parse-reel-op payload)
                (:err msg)
                  Result :err $ rt/classify-wire-error msg
                (:ok action)
                  let
                      prev-reel @*reel
                      dirty $ model/reel-op-mutates-storage? (:db prev-reel) action sid-num
                      next-reel $ reel/reel-reducer-pure prev-reel model/apply-wire-op-db action sid-num op-id now-num true
                    reset! *reel next-reel
                    let
                        frames $ sync-all-sessions! now-num
                      Result :ok $ rt/StepResult :frames frames :dirty dirty :reel-length $ rt/to-u32
                        &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 String String UInt64
            -> $ Result rt/StepResult rt/EngineError
            :features :state
          :tests $ [] $ %{} 'TestEntry (:name |multi-session-profile-and-snapshot-restore)
            :code $ quote $ let
                _0 $ .unwrap $ init-state |
                r0 $ .unwrap $ on-connect (rt/to-u32 1) (rt/to-u64 100)
                _1 $ assert= 1 $ &list:count (:frames r0)
                p0 $ :payload $ &list:nth (:frames r0) 0
                c0 $ .unwrap $ edn-diff/parse-patch-frame p0
                s0 $ match
                  edn-diff/try-patch-twig-val (edn-diff/TwigVal :nil) c0
                  (:ok v) v
                  (:err e)
                    raise $ edn-diff/twig-patch-error-message e
                r1 $ .unwrap $ on-message (rt/to-u32 1)
                  format-cirru-edn $ :: :user/sign-up $ [] |alice |123456
                  , |u1 (rt/to-u64 101)
                _2 $ assert= true $ :dirty r1
                _3 $ assert= 1 $ &+ (:reel-length r1) 0
                p1 $ :payload $ &list:nth (:frames r1) 0
                c1 $ .unwrap $ edn-diff/parse-patch-frame p1
                s1 $ match (edn-diff/try-patch-twig-val s0 c1)
                  (:ok v) v
                  (:err e)
                    raise $ edn-diff/twig-patch-error-message e
                s1-entries $ match s1
                  (:map entries) entries
                  _ $ raise "|expected TwigVal :map for s1"
                _4 $ assert=
                  Some $ edn-diff/TwigVal :bool true
                  edn-diff/twig-map-find s1-entries $ edn-diff/TwigKey :tag |logged-in?
                r2 $ .unwrap $ on-connect (rt/to-u32 2) (rt/to-u64 102)
                r3 $ .unwrap $ on-message (rt/to-u32 2)
                  format-cirru-edn $ :: :user/log-in $ [] |alice |123456
                  , |op2 (rt/to-u64 103)
                r4 $ .unwrap $ on-message (rt/to-u32 1)
                  format-cirru-edn $ :: :router/change $ {} (:name :profile)
                  , |rt1 (rt/to-u64 104)
                _5 $ assert= false $ :dirty r4
                p4 $ :payload $ .unwrap
                  find (:frames r4)
                    fn (f)
                      &= 1 $ &+ (:sid f) 0
                c4 $ .unwrap $ edn-diff/parse-patch-frame p4
                s4 $ match (edn-diff/try-patch-twig-val s1 c4)
                  (:ok v) v
                  (:err e)
                    raise $ edn-diff/twig-patch-error-message e
                s4-entries $ match s4
                  (:map entries) entries
                  _ $ raise "|expected TwigVal :map for s4"
                r4-twig $ .unwrap $ edn-diff/twig-map-find s4-entries (edn-diff/TwigKey :tag |router)
                r4-entries $ match r4-twig
                  (:map entries) entries
                  _ $ raise "|expected TwigVal :map for router"
                _6 $ assert=
                  Some $ edn-diff/TwigVal :tag |profile
                  edn-diff/twig-map-find r4-entries $ edn-diff/TwigKey :tag |name
                snap $ export-snapshot
                _7 $ assert= true $ .err? (init-state "|:: :bad (")
                _8 $ assert= true $ .err?
                  on-message (rt/to-u32 1) "|:: :bogus/op nil" |bad $ rt/to-u64 106
                _9 $ .unwrap $ init-state snap
                r5 $ .unwrap $ on-connect (rt/to-u32 3) (rt/to-u64 200)
                r6 $ .unwrap $ on-message (rt/to-u32 3)
                  format-cirru-edn $ :: :user/log-in $ [] |alice |123456
                  , |op3 (rt/to-u64 201)
                p6 $ :payload $ &list:nth (:frames r6) 0
                changes6 $ .unwrap $ edn-diff/parse-patch-frame p6
                _10 $ assert= true $ &>= (&list:count changes6) 1
              , true
        'reload! $ %{} 'CodeEntry (:doc "|Reload hook stub")
          :code $ quote $ defn reload! () &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
        'sync-all-sessions! $ %{} 'CodeEntry
          :doc "|Compute incremental TwigVal patches for all active sessions"
          :code $ quote $ defn sync-all-sessions! (now-ms)
            let
                r @*reel
                db $ :db r
                rlen $ &list:count $ :records r
                caches @*client-caches
                init-acc $ SyncAcc :caches caches :frames $ []
                next-state $ &map:fold-kv (:sessions db) init-acc $ fn (acc sid sess)
                  let
                      next-view $ model/project-client-twig db sess rlen now-ms
                      prev? $ &map:get caches sid
                      patch? $ edn-diff/diff-client-twig prev? next-view
                    match patch?
                      (:none) acc
                      (:some payload)
                        let
                            next-caches $ assoc (:caches acc) sid next-view
                            next-frames $ append (:frames acc)
                              rt/OutboundFrame :sid (rt/to-u32 sid) :payload payload
                          SyncAcc :caches next-caches :frames next-frames
              reset! *client-caches $ :caches next-state
              :frames next-state
          :examples $ []
          :schema $ quote $ Fn Number
            -> $ List rt/OutboundFrame
            :features :state
      :ns $ %{} 'NsEntry
        :doc "|WASI Component boundary server adapter for Doctalk backed by cumulo-reel.core, recollect.edn-diff, and wss.realtime"
        :code $ quote $ ns app.wasi-server
          :require (app.wasi-model :as model) (cumulo-reel.core :as reel) (recollect.edn-diff :as edn-diff) (wss.realtime :as rt)
