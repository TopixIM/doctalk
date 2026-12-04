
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
    :wasi-server $ {} (:description |) (:init-fn 'app.wasi-server/main!) (:mode :native) (:reload-fn 'app.wasi-server/reload!) (:target :wasm)
      :feature-policy $ {}
      :modules $ [] |recollect/ |calcit.std/ |cumulo-reel.calcit/
      :type-slots $ {}
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*states $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *states
            {} $ :states $ {}
              :cursor $ []
          :examples $ []
          :schema $ quote $ Ref (Map Tag Dynamic)
        '*store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *store None
          :examples $ []
          :schema $ quote $ Ref
            Option $ Map Tag Dynamic
        'connect! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect! ()
            let
                location $ js-ffi.browser/location-host
                params $ js-ffi.shared/search-params-create $ .-search location
                host $ .unwrap-or (js-ffi.shared/search-params-get params |host) (.-hostname location)
                port $ .unwrap-or (js-ffi.shared/search-params-get params |port)
                  str $ :port config/site
                opened $ fn (event) (simulate-login!) &unit
                closed $ fn (event) (reset! *store None) (js-ffi.shared/console-error! "|Lost connection!") &unit
                received $ fn (raw)
                  on-server-data $ decode-map-as raw $ Map Tag Dynamic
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
                reset! *states $ decode-map-as (update-states @*states cursor state) (Map Tag Dynamic)
              (:login/state cursor state)
                reset! *states $ decode-map-as (update-states @*states cursor state) (Map Tag Dynamic)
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
            match (get data :kind)
              (:some kind)
                if (tag? kind)
                  match (decode-map-as kind 'Tag)
                    :patch $ let
                        changes $ schema/decode-nullable-field data :data recollect.schema/decode-changes
                      when config/dev? $ js/console.log |Changes $ to-js-data changes
                      let
                          patched $ match @*store
                            (:some current) (patch-twig current changes)
                            (:none) (patch-twig nil changes)
                        reset! *store $ if
                          .none? $ nil->option patched
                          , None $ Some
                            decode-map-as patched $ Map Tag Dynamic
                    _ $ println "|unknown server data kind:" data
                  println "|unknown server data kind:" data
              (:none) (println "|unknown server data kind:" data)
            , &unit
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) (-> Unit) (:features :io :js-ffi :state) (:open :decode)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! ()
            if
              or (js-present? client-errors) (js-present? server-errors)
              hud! |error $ str client-errors &newline server-errors
              do (hud! |inactive nil) (remove-watch! *store :changes) (remove-watch! *states :changes) (clear-cache!) (render-app!)
                add-watch! *store :changes $ fn (store prev) (render-app!)
                add-watch! *states :changes $ fn (states prev) (render-app!)
                println "|Code updated."
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-app! ()
            render! (mount-target)
              comp-container
                schema/decode-nullable-field @*states :states $ fn (value)
                  decode-map-as value $ Map Dynamic Dynamic
                , @*store
              fn (action) (dispatch-action! action)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'send-op! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn send-op! (op data)
            when config/dev? $ if
              contains? (#{} :user/log-in :user/sign-up) op
              println |Dispatch op
              println |Dispatch op data
            ws-send! $ match data
              (:some value)
                {} (:kind :op) (:op op) (:data value)
              (:none)
                {} (:kind :op) (:op op) (:data nil)
            , &unit
          :examples $ []
          :schema $ quote $ Fn Tag (Option schema/WirePayload) (-> Unit) (:features :io :state)
        'simulate-login! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn simulate-login! ()
            match
              js-ffi.browser/storage-get $ :storage-key config/site
              (:some text)
                do (println "|Found storage.")
                  dispatch-action! $ schema/ClientOp :user/log-in $ schema/decode-credentials (parse-cirru-edn text)
              (:none) (println "|Found no storage.")
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.client
          :require
            respo.core :refer $ render! clear-cache! realize-ssr!
            respo.cursor :refer $ update-states
            app.comp.container :refer $ comp-container
            app.schema :as schema
            app.config :as config
            ws-edn.client :refer $ ws-connect! ws-send!
            recollect.patch :refer $ patch-twig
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
              (:none) (comp-offline)
              (:some fields)
                let
                    state $ schema/decode-nullable-field states :data $ fn (value)
                      if
                        .none? $ nil->option value
                        ContainerState :demo |
                        decode-map-as value 'app.comp.container/ContainerState
                    logged-in? $ schema/decode-nullable-field fields :logged-in? $ fn (value) (decode-map-as value 'Bool)
                    router $ schema/decode-nullable-field fields :router $ fn (value)
                      if
                        .none? $ nil->option value
                        {}
                        decode-map-as value $ Map Tag Dynamic
                    route $ schema/decode-optional-field router :name $ fn (value) (decode-map-as value 'Tag)
                  div
                    {} $ :style $ .merge ui/global ui/fullscreen ui/column
                    comp-navigation logged-in? $ schema/decode-optional-field fields :count $ fn (value) (decode-map-as value 'Number)
                    if logged-in?
                      match route
                        (:some route-name)
                          match route-name
                            :home $ div
                              {} $ :style $ {} (:padding |8px)
                              input $ {} (:style ui/input)
                                :value $ :demo state
                              space-x 8
                              <> "|demo page"
                              pre $ {} $ :inner-text
                                str "|backend data" $ format-cirru-edn fields
                            :profile $ comp-profile
                              schema/decode-nullable-field fields :user $ fn (value)
                                schema/decode-optional-field
                                  decode-map-as value $ Map Tag Dynamic
                                  , :name $ fn (name) (decode-map-as name 'String)
                              schema/decode-nullable-field router :data app.schema/decode-members
                            _ $ <> $ str router
                        (:none)
                          <> $ str router
                      comp-login $ >> states :login
                    comp-status-color $ schema/decode-optional-field fields :color $ fn (value) (decode-map-as value 'String)
                    if dev?
                      Some $ comp-inspect |Store fields $ {} (:bottom 0) (:left 0) (:max-width |100%)
                      , None
                    comp-messages
                      decode-map-as
                        .unwrap-or
                          get-in fields $ [] :session :messages
                          {}
                        Map String Dynamic
                      {}
                      fn (info d!)
                        match (get info :id)
                          (:some id)
                            when
                              not $ .none? $ nil->option id
                              d! $ app.schema/ClientOp :session/remove-message $ decode-map-as id String
                          (:none) &unit
                    if dev?
                      Some $ comp-reel
                        schema/decode-nullable-field fields :reel-length $ fn (value) (decode-map-as value 'Number)
                        {}
                      , None
          :examples $ []
          :schema $ quote $ Fn (Map Dynamic Dynamic)
            Option $ Map Tag Dynamic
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
          :schema $ quote $ Fn (Map Dynamic Dynamic) (-> respo.schema/Component)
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
                if
                  .none? $ nil->option raw-state
                  , initial-state $ decode-map-as raw-state 'app.comp.login/LoginState
              (:none) initial-state
          :examples $ []
          :schema $ quote $ Fn (Map Dynamic Dynamic) (-> LoginState)
          :tests $ [] $ %{} 'TestEntry (:name |missing-null-and-stored-credentials)
            :code $ quote $ do
              assert= initial-state $ read-login-state $ {}
              assert= initial-state $ read-login-state $ {} (:data nil)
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
                    d! $ app.schema/ClientOp :router/change $ {} (:name :home)
                  :style $ {} $ :cursor :pointer
                <> $ :title config/site
              div
                {}
                  :style $ {} $ :cursor |pointer
                  :on-click $ fn (e d!)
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
                    :on-click $ fn (e d!) (refresh-location!)
                  <> |Refresh
                space-x 8
                button
                  {}
                    :style $ .merge ui/button $ {} (:color :red) (:border-color :red)
                    :on-click $ fn (e dispatch!)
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
            :states (List app.schema/StateKey) Dynamic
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
            :extra $ Map Tag Dynamic
          :examples $ []
          :schema $ quote StructDef
        'ServerOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ServerOp (:session/connect) (:session/disconnect) (:session/remove-message String) (:user/log-in app.schema/Credentials) (:user/sign-up app.schema/Credentials) (:user/log-out)
            :router/change $ Map Tag Dynamic
            :unknown Tag Dynamic
          :examples $ []
          :schema $ quote EnumDef
        'Session $ %{} 'CodeEntry
          :doc "|Typed native session. Router and message interoperability maps remain explicit reviewed boundaries; unknown session fields survive decode/encode via extra."
          :code $ quote $ defstruct Session (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router $ Map Tag Dynamic
            :messages $ Map String Dynamic
            :extra $ Map Tag Dynamic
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
            :extra $ Map Tag Dynamic
          :examples $ []
          :schema $ quote StructDef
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
            {}
              :sessions $ {}
              :users $ {}
          :examples $ []
          :schema $ quote $ Map Tag Dynamic
        'database-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn database-to-wire (db)
            .merge (:extra db)
              {}
                :users $ filter-map-kv (:users db)
                  fn (id user)
                    MapEntryDecision :keep id $ user-to-wire user
                :sessions $ filter-map-kv (:sessions db)
                  fn (id session)
                    MapEntryDecision :keep id $ session-to-wire session
          :examples $ []
          :schema $ quote $ Fn Database
            -> $ Map Tag Dynamic
        'decode-credentials $ %{} 'CodeEntry
          :doc "|Decode the two-string legacy login List or rebuild the checked Credentials field shape from an in-memory Struct/Map during Reel replay. Existing Structs must first be converted to a Map: decode-map-as does not accept a Struct directly. No assertion or cast substitutes for field checking."
          :code $ quote $ defn decode-credentials (raw)
            if (list? raw)
              let
                  values $ decode-map-as raw $ Tuple String String
                let[] (username password) values $ Credentials :username username :password password
              decode-map-as
                if (struct? raw) (&struct:to-map raw) raw
                , 'app.schema/Credentials
          :examples $ []
          :schema $ quote $ Fn Input (-> Credentials) (:generics Input) (:open :decode)
        'decode-database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-database (raw)
            let
                fields $ .merge database $ decode-map-as raw (Map Tag Dynamic)
              Database :users (decode-nullable-field fields :users decode-users) :sessions (decode-nullable-field fields :sessions decode-sessions) :extra $ -> fields (dissoc :users) (dissoc :sessions)
          :examples $ []
          :schema $ quote $ Fn Input (-> Database) (:generics Input)
          :tests $ [] $ %{} 'TestEntry (:name |legacy-map-roundtrip-preserves-extensions)
            :code $ quote $ let
                legacy $ {}
                  :users $ {} $ |u1
                    {} (:id |u1) (:name "|迁移用户🐈") (:password |digest) (:nickname "|用户") (:avatar nil) (:custom |retained-user)
                  :sessions $ {} $ 1
                    {} (:id 1) (:user-id |u1) (:nickname nil)
                      :router $ {} (:name :home) (:data nil) (:router nil)
                      :messages $ {} $ |m1
                        {} (:id |m1) (:text |Hello)
                      :custom |retained-session
                  :pages $ {} $ :prototype true
                  :custom |retained-root
                model $ decode-database legacy
                account $ .unwrap $ get (:users model) |u1
                current-session $ .unwrap $ get (:sessions model) 1
                credentials $ decode-credentials $ [] "|迁移用户🐈" |password031
              let
                  wire $ database-to-wire model
                assert= model $ decode-database wire
                assert= (get legacy :pages) (get wire :pages)
                assert= |retained-root $ .unwrap $ get wire :custom
              assert= "|迁移用户🐈" $ :name account
              assert= None $ :avatar account
              assert= (Some |u1) (:user-id current-session)
              assert= "|迁移用户🐈" $ :username credentials
              assert= |password031 $ :password credentials
              assert= ([] "|迁移用户🐈" |password031) (credentials-to-wire credentials)
            :tags $ #{} :unit
        'decode-members $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-members (raw)
            filter-map-kv
              decode-map-as raw $ Map Number Dynamic
              fn (id value)
                MapEntryDecision :keep id $ if
                  .none? $ nil->option value
                  , None $ Some (decode-map-as value 'String)
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Number $ Option String
            :generics Input
        'decode-nullable-field $ %{} 'CodeEntry
          :doc "|Legacy wire/state field boundary: decode Some payloads and send missing fields to the same decoder as nil. Preserve old nil/default/error behavior; generic T is the actual decoder result, not a cast of unknown data."
          :code $ quote $ defn decode-nullable-field (fields field decoder)
            match (get fields field)
              (:some value) (decoder value)
              (:none) (decoder nil)
          :examples $ []
          :schema $ quote $ Fn (Map K Dynamic) K
            Fn Dynamic $ -> T
            -> T
            :generics K T
        'decode-operation $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-operation (kind data)
            match kind
              :session/connect $ ServerOp :session/connect
              :session/disconnect $ ServerOp :session/disconnect
              :session/remove-message $ ServerOp :session/remove-message $ if (string? data) (decode-map-as data 'String)
                decode-nullable-field
                  decode-map-as data $ Map Tag Dynamic
                  , :id $ fn (value) (decode-map-as value 'String)
              :user/log-in $ ServerOp :user/log-in $ decode-credentials data
              :user/sign-up $ ServerOp :user/sign-up $ decode-credentials data
              :user/log-out $ ServerOp :user/log-out
              :router/change $ ServerOp :router/change $ decode-map-as data (Map Tag Dynamic)
              _ $ ServerOp :unknown kind data
          :examples $ []
          :schema $ quote $ Fn Tag Payload (-> ServerOp) (:generics Payload) (:open :decode)
        'decode-optional-field $ %{} 'CodeEntry
          :doc "|Decode legacy missing/nil wire fields into typed Option, invoking the payload decoder only for present non-nil values. A nullability normalization at the legacy Map boundary, not a cast or a new fallback value."
          :code $ quote $ defn decode-optional-field (fields field decoder)
            match (get fields field)
              (:some value)
                if
                  .none? $ nil->option value
                  , None $ Some $ decoder value
              (:none) None
          :examples $ []
          :schema $ quote $ Fn (Map K Dynamic) K
            Fn Dynamic $ -> T
            -> $ Option T
            :generics K T
          :tests $ [] $ %{} 'TestEntry (:name |legacy-absence-preserves-zero)
            :code $ quote $ let
                decode-number $ fn (value)
                  hint-fn $ Fn Dynamic $ -> Number
                  decode-map-as value 'Number
              assert= None $ decode-optional-field ({}) :value decode-number
              assert= None $ decode-optional-field
                {} $ :value nil
                , :value decode-number
              assert= (Some 0)
                decode-optional-field
                  {} $ :value 0
                  , :value decode-number
              assert= (Some 7)
                decode-optional-field
                  {} $ |key 7
                  , |key decode-number
            :tags $ #{} :unit
        'decode-server-op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-server-op (raw)
            if (enum? raw)
              let
                  kind $ decode-map-as (&enum:nth raw 0) 'Tag
                if
                  and (= kind :unknown)
                    = (&enum:count raw) 3
                  ServerOp :unknown
                    decode-map-as (&enum:nth raw 1) 'Tag
                    &enum:nth raw 2
                  decode-operation kind $ if
                    > (&enum:count raw) 1
                    &enum:nth raw 1
                    , nil
              raise |Expected-a-Reel-operation
          :examples $ []
          :schema $ quote $ Fn Input (-> ServerOp) (:generics Input) (:open :decode)
        'decode-session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-session (raw)
            let
                fields $ decode-map-as raw $ Map Tag Dynamic
              Session :id
                decode-nullable-field fields :id $ fn (value) (decode-map-as value 'Number)
                , :user-id
                  decode-optional-field fields :user-id $ fn (value) (decode-map-as value 'String)
                  , :nickname
                    decode-optional-field fields :nickname $ fn (value) (decode-map-as value 'String)
                    , :router
                      decode-nullable-field fields :router $ fn (value)
                        decode-map-as value $ Map Tag Dynamic
                      , :messages
                        decode-nullable-field fields :messages $ fn (value)
                          decode-map-as value $ Map String Dynamic
                        , :extra $ -> fields (dissoc :id) (dissoc :user-id) (dissoc :nickname) (dissoc :router) (dissoc :messages)
          :examples $ []
          :schema $ quote $ Fn Input (-> Session) (:generics Input)
        'decode-sessions $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-sessions (raw)
            filter-map-kv
              decode-map-as raw $ Map Number Dynamic
              fn (id value)
                MapEntryDecision :keep id $ decode-session value
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Number Session
            :generics Input
        'decode-user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-user (raw)
            let
                fields $ decode-map-as raw $ Map Tag Dynamic
              User :id
                decode-nullable-field fields :id $ fn (value) (decode-map-as value 'String)
                , :name
                  decode-nullable-field fields :name $ fn (value) (decode-map-as value 'String)
                  , :password
                    decode-nullable-field fields :password $ fn (value) (decode-map-as value 'String)
                    , :nickname
                      decode-optional-field fields :nickname $ fn (value) (decode-map-as value 'String)
                      , :avatar
                        decode-optional-field fields :avatar $ fn (value) (decode-map-as value 'String)
                        , :extra $ -> fields (dissoc :id) (dissoc :name) (dissoc :password) (dissoc :nickname) (dissoc :avatar)
          :examples $ []
          :schema $ quote $ Fn Input (-> User) (:generics Input)
        'decode-users $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-users (raw)
            filter-map-kv
              decode-map-as raw $ Map String Dynamic
              fn (id value)
                MapEntryDecision :keep id $ decode-user value
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map String User
            :generics Input
        'session-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn session-to-wire (session)
            -> (:extra session)
              .merge $ {}
                :id $ :id session
                :router $ :router session
                :messages $ :messages session
              assoc-present :user-id $ :user-id session
              assoc-present :nickname $ :nickname session
          :examples $ []
          :schema $ quote $ Fn Session
            -> $ Map Tag Dynamic
        'user-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn user-to-wire (user)
            -> (:extra user)
              .merge $ {}
                :id $ :id user
                :name $ :name user
                :password $ :password user
              assoc-present :nickname $ :nickname user
              assoc-present :avatar $ :avatar user
          :examples $ []
          :schema $ quote $ Fn User
            -> $ Map Tag Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.schema
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref
            Map Number $ Map Tag Dynamic
        '*initial-db $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *initial-db
            schema/decode-database $ if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                parse-cirru-edn $ read-file storage-file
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
            let
                action $ decode-map-as (parse-cirru-edn msg) (Map Tag Dynamic)
              match (get action :kind)
                (:none) (println "|unknown action:" action)
                (:some kind)
                  if (tag? kind)
                    if
                      = (decode-map-as kind 'Tag) :op
                      let
                          op $ schema/decode-nullable-field action :op $ fn (value) (decode-map-as value 'Tag)
                        if (= op :effect/persist) (persist-db!)
                          dispatch!
                            schema/decode-nullable-field action :data $ fn (data) (schema/decode-operation op data)
                            , sid
                      println "|unknown action:" action
                    println "|unknown action:" action
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number String (-> Unit) (:features :io :state) (:open :decode)
        'on-exit! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'persist-db! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-db! ()
            let
                file-content $ format-cirru-edn $ assoc
                  schema/database-to-wire $ :db @*reel
                  , :sessions ({})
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
            clear-twig-caches!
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
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'replay-updater $ %{} 'CodeEntry
          :doc "|Reel stores heterogeneous historical record cells. Decode real session/id/time types at replay instead of claiming updater accepts arbitrary values or preserves an unrelated generic Db."
          :code $ quote $ defn replay-updater (db op sid op-id op-time)
            updater db (schema/decode-server-op op) (decode-map-as sid 'Number) (decode-map-as op-id 'String) (decode-map-as op-time 'Number)
          :examples $ []
          :schema $ quote $ Fn schema/Database Dynamic Dynamic Dynamic Dynamic (-> schema/Database) (:features :io)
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
          :code $ quote $ defn sync-clients! (reel) (begin-twig-frame!)
            let
                reel-length $ .len $ :records reel
              wss-each! $ fn (sid)
                hint-fn $ Fn Number $ -> Unit
                let
                    db $ :db reel
                    session $ get (:sessions db) sid
                    new-store $ twig-container db session reel-length
                    options $ {} $ :key :id
                    changes $ match (get @*client-caches sid)
                      (:some old-store) (diff-twig old-store new-store options)
                      (:none) (diff-twig nil new-store options)
                  when
                    not $ empty? changes
                    wss-send! sid $ format-cirru-edn $ {} (:kind :patch) (:data changes)
                    swap! *client-caches assoc sid new-store
                  , &unit
            finish-twig-frame!
            , &unit
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Database) (-> Unit) (:features :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.server
          :require (app.schema :as schema)
            app.updater :refer $ updater
            cumulo-reel.core :refer $ reel-reducer refresh-reel
            app.config :as config
            app.twig.container :refer $ twig-container
            recollect.diff :refer $ diff-twig
            wss.core :refer $ wss-serve! wss-send! wss-each!
            recollect.twig :refer $ clear-twig-caches!
            recollect.memo :refer $ begin-twig-frame! finish-twig-frame!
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
                  (:none) ({})
                  (:some session) (app.schema/session-to-wire session)
                base-data $ {} (:logged-in? false) (:session raw-session) (:reel-length reel-length)
              match maybe-session
                (:none) base-data
                (:some session)
                  match (:user-id session)
                    (:none) base-data
                    (:some uid)
                      let
                          router $ :router session
                          route-name $ app.schema/decode-optional-field router :name $ fn (value) (decode-map-as value 'Tag)
                          route-data $ match route-name
                            (:none) ({})
                            (:some name)
                              match name
                                :home $ .unwrap-or
                                  get (:extra db) :pages
                                  {}
                                :profile $ filter-map-kv
                                  twig-members (:sessions db) (:users db)
                                  fn (sid name)
                                    MapEntryDecision :keep sid $ .unwrap-or name |
                                _ $ {}
                          user $ match
                            get (:users db) uid
                            (:none) ({})
                            (:some found) (twig-user found)
                        .merge base-data $ {} (:logged-in? true) (:user user)
                          :router $ assoc router :data route-data
                          :count $ .len $ :sessions db
                          :color $ rand-hex-color!
          :examples $ []
          :schema $ quote $ Fn app.schema/Database (Option app.schema/Session) Number
            -> $ Map Tag Dynamic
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
            dissoc (app.schema/user-to-wire user) :password
          :examples $ []
          :schema $ quote $ Fn app.schema/User
            -> $ Map Tag Dynamic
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
                  db0 $ schema/decode-database schema/database
                  db1 $ updater db0 (schema/ServerOp :session/connect) 1 |connect 0
                  creds $ schema/decode-credentials $ [] "|迁移用户🐈" |secret031
                  db2 $ updater db1 (schema/ServerOp :user/sign-up creds) 1 |u1 1
                  user $ .unwrap $ get (:users db2) |u1
                  session $ .unwrap $ get (:sessions db2) 1
                  duplicate $ updater db2 (schema/ServerOp :user/sign-up creds) 1 |duplicate 2
                  duplicate-session $ .unwrap $ get (:sessions duplicate) 1
                  duplicate-message $ schema/decode-nullable-field (:messages duplicate-session) |duplicate $ fn (value)
                    decode-map-as value $ Map Tag String
                  logged-out $ updater duplicate (schema/ServerOp :user/log-out) 1 |logout 3
                  wrong $ updater logged-out
                    schema/ServerOp :user/log-in $ schema/Credentials :username "|迁移用户🐈" :password |wrong
                    , 1 |bad-password 4
                  wrong-session $ .unwrap $ get (:sessions wrong) 1
                  correct $ updater wrong (schema/ServerOp :user/log-in creds) 1 |login 5
                  profile $ updater correct
                    schema/ServerOp :router/change $ {} $ :name :profile
                    , 1 |route 6
                  removed $ updater profile (schema/ServerOp :session/remove-message |bad-password) 1 |remove 7
                  final-session $ .unwrap $ get (:sessions removed) 1
                  view $ app.twig.container/twig-container removed (Some final-session) 0
                  view-user $ schema/decode-nullable-field view :user $ fn (value)
                    decode-map-as value $ Map Tag Dynamic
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
                assert= (Some :profile)
                  get (:router final-session) :name
                assert= false $ contains? (:messages final-session) |bad-password
                assert= false $ contains? view-user :password
                assert= true $ schema/decode-nullable-field view :logged-in? $ fn (value) (decode-map-as value 'Bool)
                assert= 0 $ .len $ :sessions disconnected
                assert= 1 $ .len $ :users disconnected
              let
                  base $ schema/decode-database schema/database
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
                assert= (schema/ServerOp :unknown :unknown |legacy)
                  schema/decode-server-op $ :: :unknown |legacy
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
          :schema $ quote $ Fn app.schema/Database (Map Tag Dynamic) Number (-> app.schema/Database)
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
              {} (:name :home) (:data nil) (:router nil)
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
    'app.wasi-model $ %{} 'FileEntry
      :defs $ {}
        'ApplyOutcome $ %{} 'CodeEntry
          :doc "|Result of applying one operation to DoctalkDb, flagging whether persisted storage changed"
          :code $ quote $ defstruct ApplyOutcome (:db app.wasi-model/DoctalkDb) (:dirty Bool)
          :examples $ []
          :schema $ quote StructDef
        'CredentialsPair $ %{} 'CodeEntry (:doc "|Decoded username and password pair")
          :code $ quote $ defstruct CredentialsPair (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'DoctalkDb $ %{} 'CodeEntry
          :doc "|Closed root application database state for Doctalk"
          :code $ quote $ defstruct DoctalkDb
            :sessions $ Map Number app.wasi-model/SessionRecord
            :users $ Map String app.wasi-model/UserRecord
            :pages $ Map String String
          :examples $ []
          :schema $ quote StructDef
        'MessageRecord $ %{} 'CodeEntry (:doc "|Transient session feedback notification record")
          :code $ quote $ defstruct MessageRecord (:id String) (:text String)
          :examples $ []
          :schema $ quote StructDef
        'RouterState $ %{} 'CodeEntry (:doc "|Session client route state")
          :code $ quote $ defstruct RouterState (:name Tag)
            :title $ Option String
            :data $ Option String
          :examples $ []
          :schema $ quote StructDef
        'SessionRecord $ %{} 'CodeEntry (:doc "|Connected client session record")
          :code $ quote $ defstruct SessionRecord (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router app.wasi-model/RouterState
            :messages $ Map String app.wasi-model/MessageRecord
          :examples $ []
          :schema $ quote StructDef
        'UserRecord $ %{} 'CodeEntry (:doc "|Persisted user account record")
          :code $ quote $ defstruct UserRecord (:id String) (:name String)
            :nickname $ Option String
            :avatar $ Option String
            :password String
          :examples $ []
          :schema $ quote StructDef
        'WireOp $ %{} 'CodeEntry
          :doc "|Closed client wire operation matching Doctalk ws-edn protocol"
          :code $ quote $ defenum WireOp (:session/remove-message String) (:user/log-in String String) (:user/sign-up String String) (:user/log-out) (:router/change app.wasi-model/RouterState)
          :examples $ []
          :schema $ quote EnumDef
        'apply-connect $ %{} 'CodeEntry (:doc "|Register a new session in DoctalkDb")
          :code $ quote $ defn apply-connect (db sid)
            ApplyOutcome :db
              assoc db :sessions $ assoc (:sessions db) sid $ empty-session sid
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
                  empty-session sid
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
                  empty-session sid
                next-sess $ match
                  find-user-by-name (:users db) username
                  (:none)
                    assoc sess :messages $ assoc (:messages sess) op-id $ MessageRecord :id op-id :text (&str:concat "|No user named: " username)
                  (:some user)
                    if
                      &= (std-pure/md5 password) (:password user)
                      assoc sess :user-id $ Some $ :id user
                      assoc sess :messages $ assoc (:messages sess) op-id $ MessageRecord :id op-id :text (&str:concat "|Wrong password for " username)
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
                  empty-session sid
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
                  empty-session sid
              match
                find-user-by-name (:users db) username
                (:some _)
                  let
                      next-sess $ assoc sess :messages $ assoc (:messages sess) op-id
                        MessageRecord :id op-id :text $ &str:concat "|Name is taken: " username
                    ApplyOutcome :db
                      assoc db :sessions $ assoc (:sessions db) sid next-sess
                      , :dirty false
                (:none)
                  let
                      new-user $ UserRecord :id op-id :name username :nickname (Some username) :avatar None :password $ std-pure/md5 password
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
                      empty-session sid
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
        'cat $ %{} 'CodeEntry (:doc "|Concatenate a list of strings")
          :code $ quote $ defn cat (xs)
            foldl xs | $ fn (acc item) (&str:concat acc item)
          :examples $ []
          :schema $ quote $ Fn (List String) (-> String)
        'default-router $ %{} 'CodeEntry (:doc "|Default initial router state")
          :code $ quote $ defn default-router () (RouterState :name :home :title None :data None)
          :examples $ []
          :schema $ quote $ Fn (-> RouterState)
        'diff-client-twig $ %{} 'CodeEntry
          :doc "|Diff previous TwigVal option against next TwigVal and emit :patch ws-edn frame"
          :code $ quote $ defn diff-client-twig (prev? next-view)
            let
                changes $ match prev?
                  (:none)
                    [] $ edn-diff/TwigChange :replace next-view
                  (:some prev-view) (edn-diff/diff-twig-val prev-view next-view)
              if
                &= 0 $ &list:count changes
                , None $ Some $ edn-diff/format-patch-frame changes
          :examples $ []
          :schema $ quote $ Fn (Option edn-diff/TwigVal) edn-diff/TwigVal
            -> $ Option String
        'empty-db $ %{} 'CodeEntry (:doc "|Construct empty DoctalkDb")
          :code $ quote $ defn empty-db ()
            DoctalkDb :sessions ({}) :users ({}) :pages $ {}
          :examples $ []
          :schema $ quote $ Fn (-> DoctalkDb)
        'empty-session $ %{} 'CodeEntry
          :doc "|Construct fresh disconnected SessionRecord for sid"
          :code $ quote $ defn empty-session (sid)
            SessionRecord :id sid :user-id None :nickname None :router (default-router) :messages $ {}
          :examples $ []
          :schema $ quote $ Fn Number (-> SessionRecord)
        'find-user-by-name $ %{} 'CodeEntry (:doc "|Find UserRecord matching username")
          :code $ quote $ defn find-user-by-name (users username)
            &map:fold-kv users None $ fn (acc _k user)
              match acc
                (:some _) acc
                (:none)
                  if
                    &= (:name user) username
                    Some user
                    , None
          :examples $ []
          :schema $ quote $ Fn (Map String UserRecord) String
            -> $ Option UserRecord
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
                    &str:concat (join-spaces user-entries) "|)"
              cat $ [] "|{} (:sessions ({})) (:users " users-body "|) (:pages "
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
                , "|({})" $ &str:concat "|({} " $ &str:concat (join-spaces entries) "|)"
          :examples $ []
          :schema $ quote $ Fn (Map String String) (-> String)
        'fmt-user-record $ %{} 'CodeEntry
          :doc "|Format UserRecord as plain {} Cirru EDN map for persistence"
          :code $ quote $ defn fmt-user-record (u)
            cat $ [] "|({} (:id "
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
          :schema $ quote $ Fn UserRecord (-> String)
        'join-spaces $ %{} 'CodeEntry (:doc "|Join a list of strings with single spaces")
          :code $ quote $ defn join-spaces (xs)
            foldl xs | $ fn (acc item)
              if (&= acc |) item $ &str:concat acc $ &str:concat "| " item
          :examples $ []
          :schema $ quote $ Fn (List String) (-> String)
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
                          Result :ok $ CredentialsPair :username u :password p
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result CredentialsPair String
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
                user $ UserRecord :id |u1 :name |alice :nickname (Some |Alice) :avatar None :password $ std-pure/md5 |secret
                empty-sess $ {}
                users $ {} $ |u1 user
                pages $ {} $ |doc-1 "|Hello Doctalk"
                db $ DoctalkDb :sessions empty-sess :users users :pages pages
                txt $ fmt-db-snapshot db
                restored $ .unwrap $ parse-db-snapshot txt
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
                      Result :ok $ RouterState :name rname :data rd :title rt
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result RouterState String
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
                          Result :ok $ UserRecord :id (.unwrap-or uid fallback-id) :name uname :nickname nick :avatar av :password pwd
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc String Number
            -> $ Result UserRecord String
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
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String UserRecord)
            -> $ Result (Map String UserRecord) String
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
                  (:some user) (twig-user-view user)
                router-val $ match user?
                  (:none) (edn-diff/TwigVal :nil)
                  (:some _user)
                    let
                        route $ :router sess
                        rname $ :name route
                        route-data $ cond
                            &= rname :home
                            twig-pages-map $ :pages db
                          (&= rname :profile)
                            twig-profile-map $ project-members (:sessions db) (:users db)
                          true $ edn-diff/TwigVal :map $ []
                      edn-diff/TwigVal :map $ []
                        edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ route-tag->str rname
                        edn-diff/twig-entry-tag |title $ twig-opt-str $ :title route
                        edn-diff/twig-entry-tag |data route-data
                        edn-diff/twig-entry-tag |router $ edn-diff/TwigVal :nil
              edn-diff/TwigVal :map $ []
                edn-diff/twig-entry-tag |logged-in? $ edn-diff/TwigVal :bool logged-in?
                edn-diff/twig-entry-tag |session $ twig-session sess
                edn-diff/twig-entry-tag |reel-length $ edn-diff/TwigVal :number reel-length
                edn-diff/twig-entry-tag |user user-val
                edn-diff/twig-entry-tag |router router-val
                edn-diff/twig-entry-tag |count $ edn-diff/TwigVal :number sess-count
                edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string color
          :examples $ []
          :schema $ quote $ Fn DoctalkDb SessionRecord Number Number (-> edn-diff/TwigVal)
        'project-members $ %{} 'CodeEntry
          :doc "|Project connected sessions map sid -> Option username"
          :code $ quote $ defn project-members (sessions users)
            &map:fold-kv sessions ({})
              fn (acc sid sess)
                let
                    uname $ match (:user-id sess)
                      (:none) None
                      (:some uid)
                        match (&map:get users uid)
                          (:none) None
                          (:some u)
                            Some $ :name u
                  assoc acc sid uname
          :examples $ []
          :schema $ quote $ Fn (Map Number SessionRecord) (Map String UserRecord)
            -> $ Map Number $ Option String
        'reel-op-mutates-storage? $ %{} 'CodeEntry
          :doc "|Check whether applying ReelOp updates persisted storage fields"
          :code $ quote $ defn reel-op-mutates-storage? (db op sid)
            match op
              (:reset) false
              (:merge) false
              (:domain domain-op)
                match domain-op
                  (:user/sign-up username _)
                    .none? $ find-user-by-name (:users db) username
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
        'twig-message $ %{} 'CodeEntry (:doc "|Encode MessageRecord into TwigVal")
          :code $ quote $ defn twig-message (m)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id m
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text m
          :examples $ []
          :schema $ quote $ Fn MessageRecord (-> edn-diff/TwigVal)
        'twig-messages-map $ %{} 'CodeEntry (:doc "|Encode Map String MessageRecord into TwigVal")
          :code $ quote $ defn twig-messages-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k msg)
                append acc $ edn-diff/twig-entry-str k $ twig-message msg
          :examples $ []
          :schema $ quote $ Fn (Map String MessageRecord) (-> edn-diff/TwigVal)
        'twig-opt-str $ %{} 'CodeEntry (:doc "|Encode Option String into TwigVal")
          :code $ quote $ defn twig-opt-str (o)
            match o
              (:none) (edn-diff/TwigVal :nil)
              (:some s) (edn-diff/TwigVal :string s)
          :examples $ []
          :schema $ quote $ Fn (Option String) (-> edn-diff/TwigVal)
        'twig-pages-map $ %{} 'CodeEntry (:doc "|Encode Map String String pages into TwigVal")
          :code $ quote $ defn twig-pages-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k v)
                append acc $ edn-diff/twig-entry-str k $ edn-diff/TwigVal :string v
          :examples $ []
          :schema $ quote $ Fn (Map String String) (-> edn-diff/TwigVal)
        'twig-profile-map $ %{} 'CodeEntry
          :doc "|Encode Map Number Option String profile map into TwigVal"
          :code $ quote $ defn twig-profile-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc sid uname?)
                append acc $ edn-diff/twig-entry-num sid $ twig-opt-str uname?
          :examples $ []
          :schema $ quote $ Fn
            Map Number $ Option String
            -> edn-diff/TwigVal
        'twig-router-state $ %{} 'CodeEntry (:doc "|Encode RouterState into TwigVal")
          :code $ quote $ defn twig-router-state (r)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ route-tag->str (:name r)
              edn-diff/twig-entry-tag |title $ twig-opt-str $ :title r
              edn-diff/twig-entry-tag |data $ twig-opt-str $ :data r
              edn-diff/twig-entry-tag |router $ edn-diff/TwigVal :nil
          :examples $ []
          :schema $ quote $ Fn RouterState (-> edn-diff/TwigVal)
        'twig-session $ %{} 'CodeEntry (:doc "|Encode SessionRecord into TwigVal")
          :code $ quote $ defn twig-session (s)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :number $ :id s
              edn-diff/twig-entry-tag |user-id $ twig-opt-str $ :user-id s
              edn-diff/twig-entry-tag |nickname $ twig-opt-str $ :nickname s
              edn-diff/twig-entry-tag |router $ twig-router-state $ :router s
              edn-diff/twig-entry-tag |messages $ twig-messages-map $ :messages s
          :examples $ []
          :schema $ quote $ Fn SessionRecord (-> edn-diff/TwigVal)
        'twig-user-view $ %{} 'CodeEntry
          :doc "|Encode UserRecord public projection (excluding password)"
          :code $ quote $ defn twig-user-view (u)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id u
              edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :string $ :name u
              edn-diff/twig-entry-tag |nickname $ twig-opt-str $ :nickname u
              edn-diff/twig-entry-tag |avatar $ twig-opt-str $ :avatar u
          :examples $ []
          :schema $ quote $ Fn UserRecord (-> edn-diff/TwigVal)
      :ns $ %{} 'NsEntry
        :doc "|Closed-type WASI domain model and TwigVal projection for Doctalk"
        :code $ quote $ ns app.wasi-model
          :require (calcit.std.cirru-edn :as cirru) (calcit.std.pure :as std-pure) (recollect.edn-diff :as edn-diff)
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
        'EngineError $ %{} 'CodeEntry
          :doc "|Closed Component boundary error enum in intentional non-alphabetical order"
          :code $ quote $ defenum EngineError (:invalid-wire String) (:invalid-snapshot String) (:unknown-op String)
          :examples $ []
          :schema $ quote EnumDef
        'OutboundFrame $ %{} 'CodeEntry
          :doc "|Outbound ws-edn patch frame addressed to a client session"
          :code $ quote $ defstruct OutboundFrame (:sid UInt32) (:payload String)
          :examples $ []
          :schema $ quote StructDef
        'StepResult $ %{} 'CodeEntry
          :doc "|Batch step outcome in intentional non-alphabetical field order"
          :code $ quote $ defstruct StepResult
            :frames $ List app.wasi-server/OutboundFrame
            :dirty Bool
            :reel-length UInt32
          :examples $ []
          :schema $ quote StructDef
        'SyncAcc $ %{} 'CodeEntry
          :doc "|Pure accumulator holding updated session TwigVal caches and outbound patch frames"
          :code $ quote $ defstruct SyncAcc
            :caches $ Map Number edn-diff/TwigVal
            :frames $ List app.wasi-server/OutboundFrame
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
                Result :err $ EngineError :invalid-snapshot msg
              (:ok db)
                do
                  reset! *reel $ assert-type (reel/init-typed-reel db) (reel/TypedReelState model/DoctalkDb model/WireOp Number String)
                  reset! *client-caches $ {}
                  Result :ok &unit
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result Unit EngineError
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
                Result :ok $ StepResult :frames frames :dirty false :reel-length $ to-u32
                  &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result StepResult EngineError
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
                Result :ok $ StepResult :frames frames :dirty false :reel-length $ to-u32
                  &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result StepResult EngineError
            :features :state
        'on-message $ %{} 'CodeEntry
          :doc "|Decode and apply one ws-edn client message via cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defwasm-export on-message (sid payload op-id now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
              match (model/parse-reel-op payload)
                (:err msg)
                  if
                    and
                      &>= (&str:count msg) 8
                      &= (&str:slice msg 0 8) "|Unknown "
                    Result :err $ EngineError :unknown-op msg
                    Result :err $ EngineError :invalid-wire msg
                (:ok action)
                  let
                      prev-reel @*reel
                      dirty $ model/reel-op-mutates-storage? (:db prev-reel) action sid-num
                      next-reel $ reel/reel-reducer-pure prev-reel model/apply-wire-op-db action sid-num op-id now-num true
                    reset! *reel next-reel
                    let
                        frames $ sync-all-sessions! now-num
                      Result :ok $ StepResult :frames frames :dirty dirty :reel-length $ to-u32
                        &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 String String UInt64
            -> $ Result StepResult EngineError
            :features :state
          :tests $ [] $ %{} 'TestEntry (:name |multi-session-profile-and-snapshot-restore)
            :code $ quote $ let
                _0 $ .unwrap $ init-state |
                r0 $ .unwrap $ on-connect (to-u32 1) (to-u64 100)
                _1 $ assert= 1 $ &list:count (:frames r0)
                p0 $ :payload $ &list:nth (:frames r0) 0
                c0 $ recollect.schema/decode-changes $ .unwrap
                  nth (parse-cirru-edn p0) 1
                s0 $ match (recollect.patch/try-patch-twig nil c0)
                  (:ok v) v
                  (:err e)
                    raise $ str e
                r1 $ .unwrap $ on-message (to-u32 1)
                  format-cirru-edn $ :: :user/sign-up $ [] |alice |123456
                  , |u1 (to-u64 101)
                _2 $ assert= true $ :dirty r1
                _3 $ assert= 1 $ &+ (:reel-length r1) 0
                p1 $ :payload $ &list:nth (:frames r1) 0
                c1 $ recollect.schema/decode-changes $ .unwrap
                  nth (parse-cirru-edn p1) 1
                s1 $ decode-map-as
                  match (recollect.patch/try-patch-twig s0 c1)
                    (:ok v) v
                    (:err e)
                      raise $ str e
                  Map Tag Dynamic
                _4 $ assert= (Some true) (&map:get s1 :logged-in?)
                r2 $ .unwrap $ on-connect (to-u32 2) (to-u64 102)
                r3 $ .unwrap $ on-message (to-u32 2)
                  format-cirru-edn $ :: :user/log-in $ [] |alice |123456
                  , |op2 (to-u64 103)
                r4 $ .unwrap $ on-message (to-u32 1)
                  format-cirru-edn $ :: :router/change $ {} (:name :profile)
                  , |rt1 (to-u64 104)
                _5 $ assert= false $ :dirty r4
                p4 $ :payload $ .unwrap
                  find (:frames r4)
                    fn (f)
                      &= 1 $ &+ (:sid f) 0
                c4 $ recollect.schema/decode-changes $ .unwrap
                  nth (parse-cirru-edn p4) 1
                s4 $ decode-map-as
                  match (recollect.patch/try-patch-twig s1 c4)
                    (:ok v) v
                    (:err e)
                      raise $ str e
                  Map Tag Dynamic
                r4-map $ decode-map-as
                  .unwrap $ &map:get s4 :router
                  Map Tag Dynamic
                _6 $ assert= (Some :profile) (&map:get r4-map :name)
                snap $ export-snapshot
                _7 $ assert= true $ .err? (init-state "|:: :bad (")
                _8 $ assert= true $ .err?
                  on-message (to-u32 1) "|:: :bogus/op nil" |bad $ to-u64 106
                _9 $ .unwrap $ init-state snap
                r5 $ .unwrap $ on-connect (to-u32 3) (to-u64 200)
                r6 $ .unwrap $ on-message (to-u32 3)
                  format-cirru-edn $ :: :user/log-in $ [] |alice |123456
                  , |op3 (to-u64 201)
                p6 $ :payload $ &list:nth (:frames r6) 0
                changes6 $ recollect.schema/decode-changes $ .unwrap
                  nth (parse-cirru-edn p6) 1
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
                      patch? $ model/diff-client-twig prev? next-view
                    match patch?
                      (:none) acc
                      (:some payload)
                        let
                            next-caches $ assoc (:caches acc) sid next-view
                            next-frames $ append (:frames acc)
                              OutboundFrame :sid (to-u32 sid) :payload payload
                          SyncAcc :caches next-caches :frames next-frames
              reset! *client-caches $ :caches next-state
              :frames next-state
          :examples $ []
          :schema $ quote $ Fn Number
            -> $ List OutboundFrame
            :features :state
        'to-u32 $ %{} 'CodeEntry
          :doc "|Clamp runtime Number to UInt32 refinement for WIT boundary"
          :code $ quote $ defn to-u32 (n)
            match (number->uint32 n)
              (:ok v) v
              (:err _)
                .unwrap $ number->uint32 0
          :examples $ []
          :schema $ quote $ Fn Number (-> UInt32)
        'to-u64 $ %{} 'CodeEntry
          :doc "|Clamp runtime Number to UInt64 refinement for WIT boundary"
          :code $ quote $ defn to-u64 (n)
            match (number->uint64 n)
              (:ok v) v
              (:err _)
                .unwrap $ number->uint64 0
          :examples $ []
          :schema $ quote $ Fn Number (-> UInt64)
      :ns $ %{} 'NsEntry
        :doc "|WASI Component boundary server adapter for Doctalk backed by cumulo-reel.core and recollect.edn-diff"
        :code $ quote $ ns app.wasi-server
          :require (app.wasi-model :as model) (cumulo-reel.core :as reel) (recollect.edn-diff :as edn-diff)
