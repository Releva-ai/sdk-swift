# Changelog

All notable changes to this project will be documented in this file.

## [5.4.0] - 2026-12-08

### Changed

- **The close control is drawn OVER the content, and no space is reserved for it any more.** This
  is a visible change for every popup, flyout and bar. `[5.2.0]` gave each display type a reserved
  strip — a 48 pt band above a popup's and a flyout's content, a 44 pt gutter on a bar's trailing
  side — painted in the card's colour. A full-bleed creative therefore showed a strip of card
  colour above it with the ✕ sitting in the strip, and the author had no way to remove it. The
  band and the gutter are gone: a popup's and a flyout's content starts at the card's top edge,
  exactly where it would with no close control, and a bar's end padding is its start padding (its
  own symmetric 16). Insets that exist for other reasons stay — a flyout's status-bar inset, a
  bar's system-UI padding — and the control itself is unchanged: same position, size, styling
  keys, ≥44 pt tap target and z-order above the content, so a tap on it still closes the banner
  and never reaches the design underneath. A popup card is at least 52 pt tall, including one
  that hugs a design shorter than the control or has a shorter `cardHeight` — the 44 pt tap target at its 8 pt inset — so losing the band
  cannot cut that target down on a short card, and the slack falls below the design, which still
  starts at the card's top edge. That floor is the same number whatever `closeFontSize` says
  (every size in its clamped 8–26 range makes the same 44 pt target), so the control's styling
  never resizes a card or moves the design in it. The pullback that keeps a bar's control on
  screen when an offset carries a full-width card past the window still moves the CONTROL; it no
  longer pads the content. There is no new `cssStyles` key: this is how magellan-sdk-js has
  always drawn it and how Airship draws its dismiss button, and sdk-react-native, sdk-kotlin and
  sdk-flutter are changing to match. An author who wants copy kept clear of the ✕ adds top or
  end padding to the design's first row, which is painted in the design's own colour rather than
  the card's. Static (inline) banners have no close control and are unaffected.

## [5.3.1] - 2026-12-07

### Fixed

- **Firebase 13 consumers could not resolve this package at all.** The `firebase-ios-sdk` requirement was `"11.15.0"..<"13.0.0"`, the range `[3.1.2]` widened it to, so an app that declares `firebase-ios-sdk` itself (which the README tells integrators to do) on any 13.x version got an unsatisfiable dependency graph — the same failure Firebase 12 consumers hit before `[3.1.2]`. The requirement is now `"11.15.0"..<"14.0.0"`, so Firebase 11, 12 and 13 all resolve. The floor stays at 11.15.0 for the same reason it did then: nothing here needs a newer Firebase. The sole Firebase API this package compiles against is `Messaging.serviceExtension().populateNotificationContent(...)` in `RelevaNotificationExtension`, and `firebase-ios-sdk` 13.2.0 still declares it — both the `serviceExtension()` accessor and `populateNotificationContent(_:withContentHandler:)` are unchanged. Firebase 13's headline break — it is no longer distributed through CocoaPods — does not reach this package, which dropped CocoaPods in `[3.0.0]`. No public API and no behaviour changes.

### Changed

- **The README's Requirements and Installation sections state the wider range**, including the `.package(...)` snippet an integrator declares themselves and the Xcode "Add Package Dependencies…" steps. The iOS floor is unaffected: `firebase-ios-sdk` 13.x declares `.iOS(.v15)`, the same floor 12.x declares and the same one this package declares, so which Firebase major you resolve still does not move it. Requirements still sends the reader to Firebase's release notes for the toolchain floor of the version they land on, as `[3.1.2]` established. Capping to `"11.15.0"..<"12.0.0"` remains the documented way to stay on an older toolchain.

## [5.3.0] - 2026-11-01

Everything in this release is additive and opt-in: an app that upgrades without touching its code
compiles unchanged and behaves exactly as it did on 5.2.1.

### Added

- **`RelevaClient.handleNotificationResponse(_:)`**, the SDK's tap entry point for an app that
  keeps its own `UNUserNotificationCenterDelegate`, or that calls
  `enablePushEngagementTracking()` after `application(_:didFinishLaunchingWithOptions:)` has
  returned. iOS delivers a tap that launched a terminated app to whichever delegate is installed
  by the time that method returns, so an SDK started later — inside a `requestAuthorization`
  completion, say — never saw the tap: it was not tracked and its navigation never happened.
  Hand the response over and the SDK runs the same handling its own delegate does: engagement
  tracking (`.opened`, or `.clicked` for the action button), navigation routing and
  `onNotificationTapped`. It returns whether the notification was Releva's, so an app can route
  its own pushes on `false`. A response handed over before tracking is enabled is kept and
  processed by `enablePushEngagementTracking()` — a cold-launch tap is no longer lost. A tap is
  tracked and routed **once**: the SDK forwards Releva taps to the host's delegate, and a host
  that then hands the same tap back finds it already handled (the key is the notification
  request's identifier and the action identifier).

- **`RelevaConfig.requestsNotificationAuthorization`** (default `true`) and
  **`RelevaClient.requestPushAuthorization(options:)`.** With the flag set to `false`,
  `enablePushEngagementTracking()` no longer asks for notification permission, so an app can ask
  itself — with options the SDK's own request does not include, such as
  `.providesAppNotificationSettings`, or at a moment of its choosing — instead of racing the
  SDK's prompt. Everything else about enabling tracking is unchanged: the SDK still takes the
  delegate slot and registers its categories. `requestPushAuthorization(options:)` makes the
  request and registers for remote notifications when it is granted, whether or not tracking is
  enabled. Left at its default, the SDK asks exactly as it did on 5.2.1.

- **`RelevaClient.urlHandler`**, called first for a push whose target is a URL, for every scheme
  including http/https. Returning `true` means the app handled it and the SDK does nothing more.
  This is what keeps a universal link inside the app: iOS routes an app's own universal link to
  Safari when that app is the one opening it, so the https links the SDK opened itself left the
  app. With no handler, or one that returns `false`, the 5.2.1 behaviour is unchanged — a custom
  scheme posts `RelevaNavigateToURL`, an http/https URL is opened externally.

- **`RelevaClient.onNavigation`** and the **`RelevaNavigation`** enum (`.screen(name:parameters:)`,
  `.url(_:)`, `.inbox(messageId:)`): every push navigation, typed, on the main thread, in
  addition to the `RelevaNavigateToScreen` / `RelevaNavigateToURL` / `RelevaNavigateToInbox`
  posts and `consumePendingNavigation()`, which are all unchanged. Assigning a handler replays
  the pending navigation and consumes it, so a handler installed after a cold-launch tap still
  receives it; a navigation a handler already received is not replayed to the next one. An http/https URL the SDK opens externally is not reported, as it is not
  posted either, and neither is one `urlHandler` claims. `.inbox(messageId:)` reads the id the
  backend sends as a string (`"13"`) as well as a number.

- **`StoryPresenter`**, the UIKit counterpart of the `.storyDisplay(client:onLinkTap:)` modifier,
  alongside `BannerPresenter` and `NpsPresenter`. `StoryPresenter(host:client:onLinkTap:)`,
  bracketed by `start()` / `stop()` in the host's appearance callbacks, presents the same
  `StoryViewerView` full screen and queues stories one at a time through the same
  `StoryDisplayViewModel`, so impressions, slide views, slide clicks, completion and close are
  reported identically on both paths — a UIKit host no longer has to drive
  `StoryDisplayController` and report impressions itself. As with `BannerPresenter`, `stop()` does
  not run on `deinit`: bracket it with the host's appearance callbacks.

## [5.2.1] - 2026-10-21

### Fixed

- **The host app's `UNUserNotificationCenterDelegate` keeps working after
  `enablePushEngagementTracking()`.** The SDK takes the delegate slot and used to drop every
  callback it did not own: taps on the app's own notifications never reached the app, the app's
  own notifications were not shown while it was in the foreground, and the Settings deep link
  (`userNotificationCenter(_:openSettingsFor:)`) went nowhere. The SDK now forwards to the
  delegate that was installed when `enablePushEngagementTracking()` was called: `willPresent`
  for non-Releva notifications, `didReceive` for every tap once the SDK has handled it, and
  `openSettingsFor` always. Set your delegate before calling `enablePushEngagementTracking()`.
  The README's push section, which showed a `didReceive` implementation that could never run,
  now documents this instead.

  **Upgrade note:** `didReceive` is forwarded for Releva taps too, and the SDK already tracks
  the tap as opened. If your own `didReceive` calls `trackEngagement(userInfo:type: .opened)`
  (the snippet the old README showed, which never ran while the SDK held the delegate slot),
  remove that call, or each tap is counted twice.

- **A device whose user is not identified yet can register its push token.**
  `POST /api/v0/appPush/tokens` requires `profileId` and answers 400 without one, so every
  registration made before the host called `setProfileId` was rejected and the token was never
  stored — an anonymous install could not be reached by push at all. While the user is
  unidentified the SDK now sends the deviceId as the `profileId`: that is the profile `/push`
  creates for such a device (`userId = deviceId`), so the token is filed under the same profile
  the device's events go to. This applies inside `NetworkService.registerPushToken` too, whose
  signature is unchanged (`profileId: String?`, nil now meaning the deviceId). What is stored is
  unchanged — the SDK's own profile id stays nil, and the token is still recorded as uploaded for
  no profile — so the host's first `setProfileId` re-registers it under the real id. That
  re-registration now also fires on the first `setProfileId`; it previously only fired when one id
  replaced another, which never happens to a device that was anonymous. The profile id stored
  with the upload is the one that was sent, and the write is skipped if the host identified the
  user while the request was in flight, so a slower overlapping upload can no longer overwrite a
  newer identification's record with a stale one. `setProfileId` landing while an upload triggered
  by `refreshPushToken()` is still in flight no longer gets swallowed by that call's in-flight
  guard either: it is queued and replayed as soon as the in-flight request completes, so the token
  is still re-filed under the real id instead of waiting for the next foreground.

## [5.2.0] - 2026-10-04

### Added

- **The banner editor's card chrome and position keys are honoured on every display type.** A
  popup, a flyout and a bar read the nine `cssStyles` keys the editor writes —
  `cardBackgroundColor`, `cardWidth`, `cardHeight`, `cardBorderRadius`, `contentVerticalAlign`,
  `cardPositionVertical`, `cardPositionHorizontal`, `cardOffsetVertical`, `cardOffsetHorizontal` —
  so a card the author coloured, rounded, sized, moved or nudged renders that way. Every key is
  resolved against its documented default, compared trimmed and lower-cased, and a key at its
  default runs the path it ran before. Bars and flyouts are laid out as sdk-react-native lays them
  out on iOS, which is the reference for every mobile SDK (see Changed below). A bar reads the
  horizontal keys too, as sdk-react-native, sdk-kotlin and sdk-flutter do; the web SDK does not.
- **Banners carry the accessibility identifiers sdk-react-native sets as testIDs**:
  `releva-banner-close` on the close control's whole tap target, `releva-banner-<token>` on the
  popup or flyout card, the bar's positioning layer and a static banner, and
  `releva-banner-placement` on the box a popup or a sized flyout is placed in.
- **Stories and the NPS survey carry the accessibility identifiers sdk-react-native sets as
  testIDs.** The story viewer: `releva-story-<token>` on the viewer, `releva-story-close` on the
  close control, `releva-story-slide-<index>` on the slide surface (the 0-based index of the slide
  on screen, so it changes as the story advances) and `releva-story-action` on the action button.
  The survey: `releva-nps-<token>` on the sheet, `releva-nps-score-<n>` on each score from 0 to
  10, `releva-nps-skip`, and on the follow-up step `releva-nps-comment` and `releva-nps-submit`.
  The viewer, the sheet and the slide are containers, so the views inside stay reachable; labels
  and traits are unchanged. `releva-nps-comment` is on a container framed by the comment's text
  view, because an identifier set on a `TextEditor` does not reach the `UITextView` it is drawn
  with. The story close control's whole 28 pt frame is now its tap target.

### Changed

- **A Releva push that arrives in the foreground is also listed in Notification Center**
  (`willPresent` answers `[.banner, .list, .sound, .badge]`), as sdk-react-native's foreground
  pushes are, so it can still be opened after the banner goes away.

- **`BannerDisplayController.showBanner(_:)` returns whether a display surface received the
  banner** (`@discardableResult`, so existing calls compile unchanged): `false` when nothing is
  subscribed to `bannerPublisher`.

- **A bar is a layer and a card, as in sdk-react-native.** The layer spans the window below the
  status bar, pinned to the edge `cardPositionVertical` (else `displayPosition`) names, or spans
  that height with the card centred in it for `center`. The card is `cardWidth` wide (or the full width) at the side
  `cardPositionHorizontal` names, `cardHeight` tall (or as tall as its content), rounded by
  `cardBorderRadius`, with `contentVerticalAlign` placing the design in it, and the offset keys
  translate it after layout. The card pads the design 16 on the leading side and 12 above and
  below, and pads by the home indicator when it is the bottom bar flush with that edge.
  Touches beside a narrowed or moved card reach the app.
- **A bar's card is unpainted unless `cardBackgroundColor` is authored.** It no longer paints the
  first row's colour or the system background behind the design, and draws no shadow, so a design
  that paints nothing shows the app through it, and `cardBackgroundColor` at its default
  `#fefefe`, in either letter case, draws exactly what no key draws.
- **A flyout is 80% of the window wide**, against the side `cardPositionHorizontal` (else
  `displayPosition`) names, where it was its content's width capped at 72%. With no size key it
  runs from the top of the screen to the bottom and insets its content and close control by the
  status bar and the home indicator; with `cardWidth` or `cardHeight` it is placed inside the safe
  area. `cardHeight` hangs it off `cardPositionVertical` (top, centre or bottom), the offset keys
  move it with the sign of the side it is docked to, `cardBorderRadius` clips it and
  `contentVerticalAlign` places the design in it.
- **The close control is placed and drawn as in sdk-react-native.** Its visible button sits 8 in
  from a popup's or a flyout's top corner and 4 in from a bar's content corner (above the content
  on a bottom bar), and the 44 pt tap target grows outward around it. A right-hand flyout's
  control sits on its inner, left edge. The ✕ is two 2 pt strokes `closeFontSize` long, with no
  shadow.
- **A newer popup or flyout replaces the one on screen, as in sdk-react-native.** A popup and a
  flyout share one slot: the newest to arrive is shown and the one it replaces goes away without a
  `bannerClose`, where a second one used to wait until the first was closed. Every one that
  arrives is counted, including one replaced at once. Arrival order decides, so a popup that waited
  for its images does not replace a newer one already on screen.
- **A tap on a bar's card outside its design does nothing, as in sdk-react-native.** It used to
  close the bar. The ✕ and links inside the design are unchanged, and touches beside a narrowed or
  moved card still reach the app.
- **A flyout dims the rest of the screen and closes on a tap there, as in sdk-react-native.** The
  dim is black at 50% over the whole window, the app's bars included, and the tap reports a
  `bannerClose`, as the ✕ does. The page beside a flyout used to stay usable.
- **A top bar starts below the status bar, as in sdk-react-native.** sdk-react-native draws a bar
  inside the host's content, which on iOS starts below the status bar, so its card has no
  status-bar padding. A top bar now starts at the safe-area top, a centred bar is centred between
  there and the screen's bottom, and a `cardHeight` of 120 is 120 points of content area that
  `contentVerticalAlign` aligns in. A bottom bar still reaches the screen's bottom edge with the
  home indicator padded inside its card, as sdk-react-native's does. Percentages still resolve
  against the window.
- **A popup dims the rest of the screen black at 50%, as in sdk-react-native.** The design's
  `popupOverlay_backgroundColor` and the `overlayColor` style key are no longer read; the card
  itself is unchanged.
- **`BannerPresenter` lays bars out as the SwiftUI modifier does, as in sdk-react-native.** The
  bars are drawn in one layer over the host's view with the modifier's layout: a top bar starts at
  the host's safe-area top with no inset in its card, a centred bar is centred between there and
  the bottom edge, and a bottom bar runs to the bottom edge with the bottom inset inside its card,
  where the presenter's bars used to end at the safe-area bottom. Over a scroll view, such as a
  `UITableViewController`'s table, the layer covers its visible frame, also when the table moves
  its own offset as sections are inserted or deleted above the rows on screen, and stays above the
  rows and section headers, so the bars neither scroll nor go under a pinned header. The layer
  passes touches beside a narrowed or moved card through to the host.
- **A flyout slides up from the bottom of the screen when it opens and back down when it closes,
  and a popup fades in and out, as in sdk-react-native**, whose `Modal` is
  `animationType="slide"` for a flyout and `"fade"` for a popup. The banner and its dim move or
  fade together, with the spring UIKit gives a `.coverVertical` or `.crossDissolve` modal, half a
  second each way; the SwiftUI modifier's popup used to appear and vanish at once. The way in is
  chosen when the overlay opens and is the way out, as a Modal keeps the style it was presented
  with: a popup and a flyout replacing each other swap in place, and the overlay then leaves as
  it came in. `BannerPresenter` sets its overlay's transition style once, when it presents it, and
  keeps drawing a closed popup or flyout while the overlay goes. Bars keep their transitions.
  Reduce Motion is not consulted, as sdk-react-native does not consult it.

### Fixed

- **A popup or a flyout is shown once per session, as in sdk-react-native.**
  `BannerManagerService` forgot what it had shown on every push response, so a popup the server
  delivers again was shown again each time its screen was re-entered. The tokens of popups and
  flyouts that were shown are now kept for the session and shared by every manager instance;
  `initialize` and `dispose()` leave them alone. Bars and static banners, which only a new
  response can put back on screen, are still shown by every response that carries them. A popup
  counts as shown only if a display surface was subscribed when it fired, so one emitted before
  any surface existed keeps its showing. The memory is cleared when a new session starts (cold
  start, or a return after more than 30 minutes in the background) and when the client is shut
  down, since a replacement client continues the device session instead of starting one.
- **A positive offset moves a card AWAY from the edge it is anchored to.** `cardOffsetVertical`
  and `cardOffsetHorizontal` are a gap from an anchored edge, not a translation, so an `end`
  anchor (`bottom` / `right`) negates: `24px` on a bottom-anchored card lifts it 24 points off
  the bottom, and a negative value is what lets a card bleed past its edge. This SDK translated
  the raw value, which moved a bottom-anchored card further down and off screen. The contract is
  `constants/banner-chrome-css-styles.md`; magellan-sdk-js, sdk-kotlin and sdk-flutter read it
  this way.
- **The close control no longer covers the copy.** It is drawn over the content, so a design laid
  out to the full width ran underneath it and the tail of a headline was painted beneath the ✕.
  Each display type now keeps clear the space sdk-react-native keeps: a popup and a flyout a band
  at the top of their content (the control's 8 pt inset, its visible button and 8 of clearance —
  48 pt at the default size), a bar a gutter on its trailing side (4, the button and 8 — 44 pt).
  Both grow with `closeFontSize`. When `cardHeight` is authored the band comes out of that height,
  so the card keeps the size it asked for and `contentVerticalAlign: bottom` copy stays inside it;
  a content-sized popup grows by the band.
- **A flyout's reserved band is painted with the first row's colour, not the last.** The strip
  the band opens above the content sat over the `ZStack`'s own background, which is the colour
  computed for the bottom of the drawer; a drawer whose first row is dark and whose last row is
  pale showed a pale strip above a dark first row. It now paints with the colour already computed
  for the top.
- **The close button is styled from `cssStyles`, the way the web draws it.** `closeButtonColor`
  and `closeButtonBackgroundColor` now accept every CSS form the editor writes — `#rgb`, `#rgba`,
  `#rrggbb`, `#rrggbbaa` (alpha last), `rgb()`, `rgba()`, `transparent` — so the admin default
  `#000` on `#fff` is no longer dropped. `closeButtonBorder` is read as the CSS shorthand
  (`2px solid #e00000`): its width and colour are drawn as a solid stroke, and an absent, empty,
  `none` or colourless value draws NO border, replacing the fixed grey ring this SDK drew.
  `closeFontSize` sizes the glyph (clamped to 8–26 pt; the visible button is
  `max(32, size + 18)`, so at most 44, and the tap target stays at least 44 pt) and
  `closeButtonBorderRadius` its corners (capped at half the side, so the default 20 is a circle).
  The web-only keys (`closeButtonSymbol`, `…Padding`, `…FontWeight`, `…LineHeight`,
  `…TopPosition`, `…RightPosition`) are ignored, and the design's `popupCloseButton_*` values are
  no longer read. A banner at the server defaults now shows a BLACK ✕ on a white circle with no
  ring, where it showed a dark-grey ✕ with a grey ring — intended: it is what the web shows.
  `DesignRenderer.parseColor(css:)` gained the same colour forms for design colours too.
## [5.1.0] - 2026-09-09

Everything here comes from the first pass over the SDK on a physical iPhone (iOS 26) since 1.0.2, run through the example app (`Releva-ai/example-swift`).

### Added

- `RelevaClient.shutdown()`. A host that rebuilds its client on login or logout left the previous instance alive, and that instance kept re-registering the push token under the old profile on every foreground. `shutdown()` stops tracking, and `refreshPushToken()` is a no-op on a shut-down client. Call it before dropping the old client.
- `RelevaClient.reportScrollPercentage(_:)` and the `relevaScrollTracking(_:)` SwiftUI modifier, which observes the underlying `UIScrollView`. Scroll-triggered banners and stories never fired before: the preference-based reporter does not deliver on iOS 26.
- A public initialiser for `StoryViewerView`, so a `UIHostingController` outside the SDK can present a story.
- `os_log` logging (subsystem `ai.releva.sdk`) for the SDK and the notification extension, so Console.app can filter it. The response debug line names the banners with their trigger, the stories and the NPS survey with its trigger and cancel events; every banner trigger firing is logged.

### Changed

- Banners. Popups are a design-sized card with a native close button; the bar follows the web chrome; the flyout on phones is an edge-flush, full-height drawer filled with the design's colours (a deliberate deviation from the web side panel, which does not fit a phone). Popup, flyout and bar are hosted in a window above the app's navigation and tab bars. Popups and flyouts queue instead of overwriting each other; a design's images are prefetched before the overlay shows; card height is measured from the content; image blocks keep their source width as on the web; a design with no rows or content is skipped and not counted.
- NPS. The sheet background and the comment editor use the survey's colours, so a dark-mode device no longer gets a white card with unreadable text. Custom-event triggers and `cancelOnEvents` are driven by `trackCustomEvent(_:)` and by cart and wishlist changes, reported as the backend's own event actions (`cartCreate`, `cartAdd`, `cartRemove`, `cartUpdate`, `wishlistCreate`, `wishlistAdd`, `wishlistRemove`), not only by `trackEvent(_:)`. A response with no page context (a cart/wishlist sync, a bare custom event) that carries no survey keeps the held configuration instead of forgetting it; a response for a named screen still clears it, so a survey armed on one screen cannot fire on a different one the admin never targeted.
- Stories. Following a link in a slide dismisses the viewer without a `storyClose`, as the web does when the page navigates away.
- `push(_:incrementViews:)` calls `validate()` on the request before building the payload. The validation rules existed but were never invoked, so an empty search query or an unpaid checkout went out on the wire.

### Fixed

- Notification extension: replies to the request exactly once, including when the system's expiry callback and an in-flight image download race each other; transcodes WebP and HEIC attachments to JPEG so they display, decoding through a bounded ImageIO thumbnail rather than the full bitmap so a camera-resolution photo cannot get the extension jetsammed; refreshes the `RELEVA_DYNAMIC` action label on every push instead of showing the first one.
- Push: a tap is recognised regardless of which notification it is — a Releva tap is additionally logged by its `click_action` when debug logging is on; a navigation request that arrives on a cold launch is buffered until the host drains it; the token is re-registered when the profile changes; the inbox cache is scoped to the profile it belongs to, including the anonymous-to-identified transition, which a missing owner key previously let through unscoped.
- `RelevaClient.shutdown()` also resets the process-wide session tracker, so the replacement client gets its own instead of the old, disposed one; restores whatever notification-centre delegate was installed before the SDK's, rather than clearing the slot; and a push-token-refresh callback still in flight when `shutdown()` runs can no longer re-bind the token to the old profile.
- Banner text decodes the HTML entities Unlayer emits; carousel tap zones and sizing; the overlay window is created even when the first screen appears before the scene, and a live screen is re-attached to it when a banner arrives. A design's image prefetch now actually returns within its timeout instead of blocking on `URLSession`'s own; a banner whose prefetch is cancelled by a tab switch, or one still queued behind another when the tab switch happens, can be shown again instead of being silently dropped for the rest of the session; `reportScrollPercentage(_:)` replays the last reported offset after a screen's banners and stories are re-initialized, so one returned for a threshold the user already scrolled past fires immediately rather than waiting for a scroll that may never come.
- Stories: the same story is not queued twice; links and buttons inside a slide receive taps (the tap zones are the outer thirds); each slide shows its own image instead of the first slide's; the next queued story is presented after the previous cover has left the screen; an action button with no destination URL (a "dismiss"-style close button) now takes the story down instead of doing nothing after being tapped.

## [5.0.0] - 2026-08-12

### Changed

- **BREAKING: every completion handler in the public API is replaced by `async`, and the completion-handler forms are deleted rather than deprecated.** On `RelevaClient`: `push(_:)`, `trackScreenView(...)`, `trackProductView(...)`, `trackSearchView(...)`, `trackCheckoutSuccess(...)`, `trackCustomEvent(_:)`, `registerPushToken(_:deviceType:)` and `submitNpsResponse(token:score:comment:)`. On the services: `EngagementTrackingService.getPendingEventCount()`, `EngagementTrackingService.getStatistics()` and `NotificationService.requestAuthorization()`. All thirteen public `NetworkService` methods went the same way, and `InboxService`'s six methods were rewritten against them. Three of the client methods (`push`, `trackScreenView`, `registerPushToken`) already had an `@available(iOS 15.0, *)` async twin that wrapped the completion form in a `withCheckedThrowingContinuation`; those twins are gone too and their names now belong to the real implementations, which is a strict improvement rather than a rename — a continuation body runs synchronously on the caller's actor, so the twins did nothing for the main thread (see the audit bullet below), and the package's platform floor is already `.iOS(.v15)`, so the availability annotation was buying nothing either. `push` and the five `track*` methods are `@discardableResult ... async throws -> RelevaResponse`: the response was always there and the completion form let you ignore it, so the attribute keeps a fire-and-forget `try await client.trackScreenView(...)` from becoming an unused-result warning. `registerPushToken` returns `Void` rather than the `Bool` its async twin returned — the flag was `true` on every path that reached the handler, so `throws` already carries everything it carried. The `NetworkResult<T>` enum and the `CompletionHandler<T>` typealias are deleted with the last of their users. Methods that only touch local state stay synchronous and unchanged: `setProfileId`, `setDeviceId`, `setEndpointOverride`, `setAppVersion`, `getDeviceId`, `getProfileId`, `getCart`, `clearCartStorage`, `getWishlist`, `clearWishlistStorage`, `trackEvent`, `enablePushEngagementTracking`, `trackEngagement`, `isRelevaMessage`, `startTracking`, `stopTracking` and `clearPendingEvents`. A second group keeps its synchronous signature even though it does reach the network — `setCart`, `setWishlist`, `bannerImpression`, `bannerAction`, `storyImpression`, `storyAction`, `refreshPushToken`, `flush`, `initializeInbox` and every method on `InboxService` — because their callers are SwiftUI view bodies, UIKit action handlers and lifecycle hooks that cannot await; each opens a `Task` internally and reports failure through debug logging, as before. The README gains a "Migrating to 5.0.0" section listing every old→new signature with before/after call sites.
- **BREAKING: `EngagementTrackingService.getStatistics()` returns a typed `EngagementStatistics` instead of `[String: Any]`.** The new struct is `Sendable` and `Equatable` with `pendingCount`, `isTracking`, `isSending`, `batchSize`, `batchInterval` and `eventTypes` — the same six keys the dictionary carried, under the same names, so migrating is a matter of dropping the subscript and the cast. An untyped dictionary is what `[4.0.0]` removed from the model layer, and it matters more here than it did there: the value now crosses from the tracking queue to whoever awaited it, which a `[String: Any]` cannot do without an `@unchecked` escape hatch.
- **The engagement callback fan-out is a `TaskGroup`, and `CallbackOutcome` is gone.** `NetworkService.sendEngagementEvents` fired each deduplicated callback URL inside a `DispatchGroup` and folded the results into a shared `CallbackOutcome` — the lock-guarded, `@unchecked Sendable` box added in `[3.1.1]` precisely because those callbacks race each other. Each child task now returns its own `Bool` and `withTaskGroup` folds them in the parent, so there is no shared mutable state left to guard and no lock to get wrong. Behaviour is unchanged: dedup is still `Set(events.compactMap { $0.callbackUrl })`, an unparseable URL is still skipped without failing the batch, a non-HTTP response still counts as a success, and the batch still succeeds only when every callback did. "Calls back exactly once" is no longer a property that can be violated — it is what `await` means — so the `[3.1.1]` test that pinned it now says so in its comment instead of asserting something that cannot fail; the other four failure-path cases from that release are unchanged in substance and still cover a transport error, a >= 400 status, several failures at once and an unparseable URL skipped mid-batch.
- **The `@MainActor` audit: request serialization and response decoding no longer run on the main thread.** `NetworkService` is deliberately not `@MainActor` and every method on it is now a nonisolated `async` function, so under SE-0338 its body runs on the cooperative pool even when awaited from `@MainActor RelevaClient`. That is a real move rather than a relabelling: in `[4.2.0]` `executeRequest` hopped to `DispatchQueue.main.async` *before* handing the data to its completion handler, so `RelevaResponse.from(jsonData:)` — a full `JSONDecoder` pass over every banner, story, recommender and NPS payload in the response — decoded on the main thread, and `JSONSerialization.data(withJSONObject:)` ran synchronously on whichever thread called in, which for a `@MainActor` client is the main one. Both now run off it, and the main hop is deleted rather than moved, because an `async` method already resumes its caller on the caller's actor. What deliberately stays on the main actor is `buildContext(...)` and the `toDict()` payload assembly: they read `@MainActor`-isolated client state (profile ID, device ID, cart, wishlist) and `@MainActor SessionService.shared.getSessionId()`, so moving them would mean either hopping back for every read or making that state `Sendable` and copying it, and the work itself is dictionary building over the host's own cart with no I/O and no serialization. `StorageService` also stays synchronous and on the caller: its `UserDefaults` access is scalar get/set over an in-memory cache, with one `JSONEncoder` pass over the host's own cart in `setCart`/`setWishlist` and one `JSONDecoder` pass in `loadStoredData()` at init. No claim is made about how much main-thread time any of this saves — none of it was measured, and this work has no Mac or simulator to measure on.
- **`InboxService` uses `Task { @MainActor }` and `async let` instead of thread checks and a `DispatchGroup`.** Every mutating method opened with `if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }` and closed each network callback with another `DispatchQueue.main.async`, because `state` is `@Published` and read by SwiftUI. The whole body of each now runs in a `Task { @MainActor [weak self] in ... }`, so the compiler enforces what the thread check was asking for politely, and `refresh()`'s two parallel fetches are an `async let` pair rather than a `DispatchGroup` with three captured `var`s. **One behaviour change falls out of it:** called *from* the main thread, the optimistic update in `markAsRead` / `markAllAsRead` / `deleteMessage` used to apply synchronously before the call returned, and now lands on the next main-actor turn instead. Nothing in the SDK reads `state` synchronously after calling these and a SwiftUI observer sees the same values either way, but host code that read `InboxService.shared.state` on the line after `markAsRead(_:)` will now see the pre-update value.
- **`EngagementTrackingService` stays a class rather than becoming an `actor`.** `startTracking`, `stopTracking`, `trackEvent`, `flush` and `clearPendingEvents` are all called from synchronous contexts that cannot await — `RelevaClient`'s own synchronous surface, and the `UNUserNotificationCenterDelegate` callbacks in `NotificationService` — so converting the type would have forced five more methods async, beyond what this release set out to change. Its serial `DispatchQueue` remains the home of `pendingEvents` and `isSending`, the two new `async` methods bridge to it with `withCheckedContinuation`, and the batch send hops back onto it in a new `finishBatch(_:delivered:)` so that state stays queue-confined. `batchTimer` is the one exception: `startTracking()`/`stopTracking()` write it directly rather than via `queue.async`, so `getStatistics()`'s `self.batchTimer != nil` read is reporting on state that isn't actually queue-confined, only conventionally called from the main actor on both sides. Pre-existing in `[4.2.0]`'s equivalent code, not introduced here, and not changed in this release.
- **`RelevaClient`'s fire-and-forget paths use `Task` instead of nested completion handlers.** `bannerImpression`, `bannerAction`, `storyAction`, `refreshPushToken` and the `setCart` / `setWishlist` auto-syncs stay synchronous for their callers, which are UI event handlers, and each now opens a `Task` with a `do`/`catch` rather than switching on a `NetworkResult`. `refreshPushToken`'s in-flight guard is cleared in a `defer`, so every exit path clears it, including a thrown error — previously it was cleared on each completion branch by hand.
- **`push(_:incrementViews:)` is split into a synchronous `preparePush` and an asynchronous `send`, so the `setCart` / `setWishlist` auto-syncs still build their payload at the call site.** In `[4.2.0]` those two called `push` directly: the payload and the context were assembled inline, on the caller's turn, and only the completion handler was deferred. Wrapping the call in a `Task` would have moved the whole assembly — cart, wishlist, profile ID, device ID, `profileChanged`/`deviceIdChanged`, `mergeProfileIds`, the session and the view counter — to whenever that `Task` happened to run, so anything else in the same run-loop turn could rewrite what went on the wire: two `setCart` calls would both push the final cart, and a `setProfileId(_:skipMergeWithPreviousProfileId: true)` on the next line would put the previous user's cart on the wire under the new profile with no merge to stitch it back. `preparePush` returns the finished payload and context (or `nil` when tracking is off) and the `Task` only awaits `send`, which keeps the whole payload pinned to the call site rather than one field of it. `push` itself is `preparePush` followed by `send`, so the public path is unchanged.
- **Two regressions introduced by this migration were caught and fixed before release, so neither is a behaviour change relative to `[4.2.0]`:** a cancelled retry backoff in `NetworkService.executeRequest` could let a bare `CancellationError` escape instead of the `RelevaError` every other exit from that method produces (`Task.sleep(nanoseconds:)` between retries is now wrapped in its own `do`/`catch` that maps cancellation the same way); and the new `async` `NotificationService.requestAuthorization()` lacked `@discardableResult`, forcing its own call site inside `initialize()` to discard the result with `_ =` (now removed along with the reason for it).
- **`submitNpsResponse` no longer spends its one silent retry on a cancelled task.** The retry is new in this release only in shape — 4.x retried from the completion handler — but `async` adds a caller who can cancel, and since `NetworkService` maps cancellation to `RelevaError` the `catch` cannot tell it apart from a server error. It now checks `Task.isCancelled` and rethrows, so a survey submission abandoned by its caller costs one request rather than two.

### Removed

- An unreachable `guard let data = data else { throw .invalidResponse("No data received") }` in the request path. `URLSession.data(for:)` returns a non-optional `Data`, so the branch that the completion-handler API forced on that code has no counterpart under `async` and is deleted rather than carried across as a defensive `if`.

### Fixed

- **`InboxService.refresh()` guards against overlapping `refresh()` calls only, via its own `isRefreshing` flag — not against `loadMore()`.** Under 4.x's `DispatchGroup`, an overlapping `refresh()` had a race with a narrower window than `async` allows: two full in-flight `Task`s can now interleave their responses, so whichever lands second wins `state.messages` regardless of which was *called* second, and can flip `isLoading` back to `false` while the other call still expects it to be `true`. An earlier version of this fix shared `state.isLoading` with the guard `loadMore()` already had, which closed that race but introduced a new one: a `refresh()` triggered by a silent push (`handleSyncSignal()`) or a stale-cache check (`refreshIfStale()`) was silently dropped, with no retry, for the entire duration of an unrelated `loadMore()` pagination request. `isRefreshing` guards `refresh()` against only a second `refresh()`, so that drop no longer happens; `loadMore()`'s own guard on `state.isLoading` is unchanged and unaffected. What is deliberately *not* fixed here is a `loadMore()` that is already in flight when a `refresh()` lands: it resumes afterwards and appends a page from the pre-refresh cursor. `[4.2.0]` behaved the same way — its `refresh()` had no guard at all and cleared the same `isLoading` from `group.notify` — and closing it needs a generation stamp on `state` that this release does not add.
- **`EngagementTrackingService.deinit` no longer starts new work on its background queue.** It called `stopTracking()`, which calls `processBatch()`, which does `queue.async { self.pendingEvents … }` — escaping `self` out of an object whose `deinit` is already running. Swift does not resurrect, so the memory is freed as soon as `deinit` returns and the background queue then dereferences it: a use-after-free, and a nondeterministic one. It is pre-existing — `[4.2.0]` has the same three lines — and it never fired, because nothing ever released the service — `RelevaClient` holds one for the process lifetime — but `EngagementTrackingServiceTests`, new in this release, builds and drops one per test, which made it reachable and crashed the test bundle. `deinit` now only invalidates the batch timer. Nothing is lost by not flushing there: `trackEvent(_:)` already persists each event through `storage.addPendingEngagementEvent(_:)` as it arrives and `init` reloads them, and `stopTracking()` keeps its `processBatch()` for callers that ask for it explicitly.

### Notes

- **Swift 6 language mode is still not enabled** and `swift-tools-version` is unchanged. Whatever this release does for strict-concurrency diagnostics is unmeasured, and nothing is claimed about it.
- **The wire format is unchanged.** `buildRequest` and `buildPushPayload` are untouched, `PushPayloadIdentityTests` needed no edit, and `PrivacyInfo.xcprivacy` is unchanged because no data this SDK collects or transmits changed.
- `SDKVersion.current` is `5.0.0`, which `SDKVersionChangelogTests` pins to the heading above.

## [4.2.0] - 2026-08-12

### Added

- **UIKit presenters for banners and NPS surveys: `BannerPresenter(host:client:onLinkTap:)` and `NpsPresenter(host:onSubmit:onSkip:)`.** Both are `@MainActor public final class`es with a `start()` / `stop()` pair to bracket with the host's `viewWillAppear` / `viewWillDisappear`, and both hold the host weakly. Until now the only way to show a banner or a survey was `View.bannerDisplay(client:targetSelector:onLinkTap:)` or `View.npsDisplay(onSubmit:onSkip:)`, so a UIKit app had to stand up a `UIHostingController` wrapping an otherwise empty SwiftUI view just to get a modifier onto the screen. Neither presenter reimplements any rendering: they host the same SwiftUI views the modifiers do inside `UIHostingController`s. `BannerPresenter` owns a `BannerDisplayViewModel` — the same class the modifier drives — subscribes to its `@Published` banner state and mirrors that into UIKit, so impressions, clicks and dismissals are reported by the same code on both paths and cannot drift apart. A popup and a flyout are two slots in one hosted `BannerOverlayView` presented `.overFullScreen`, rather than a modal each: two banners arriving together then stack exactly as they do in SwiftUI, with no per-banner modal bookkeeping to go stale when dismissing one takes the other down with it. Both presenters present from `host.topMostPresentedViewController` (a new internal `UIViewController` extension, skipping anything mid-dismissal) so a banner or survey arriving while the app already has a modal up is shown over it instead of failing with "already presenting". Bar banners are the exception to the modal approach: a modal would black the whole screen out for a strip of chrome, so each screen edge gets a child view controller hosting a `BannerBarStackView` that is empty — and therefore zero-height and untouchable — until a bar for that edge arrives. Those two children are pinned to the host's `safeAreaLayoutGuide`, so rotation is Auto Layout's problem rather than the presenter's; on iOS 16 and up their height comes from `UIHostingController.sizingOptions = .intrinsicContentSize`, and below that, where `sizingOptions` does not exist, from a height constraint the presenter sets from `sizeThatFits(in:)` on each reconcile. That iOS 15 fallback re-measures when the banner set changes but not when the host's width changes, so a bar that appears in one orientation and is still up after a rotation can be mis-measured until the next banner event; it is not re-measured on rotation in this release.
- **A README "UIKit Integration" section**, covering all four surfaces a UIKit app needs and not just the two new presenters: banners and NPS through the presenters, stories by presenting `StoryViewerView` in a `UIHostingController`, and inbox messages by putting `InboxMessageView` in one — both pushed onto a `UINavigationController` and presented modally. It also shows subscribing to `StoryDisplayController.shared.storyPublisher` directly with Combine and tearing the subscription down, since a story arrives as a display event rather than through a presenter. Every snippet was written against the actual initialisers rather than from memory: that is what `StoryViewerView`'s new `public init` below exists for, and it is why the story sample calls `RelevaClient.storyImpression(_:)` explicitly — `StoryViewerView` reports slide views, slide clicks, completion and close, but not the story-level impression, which the SwiftUI `storyDisplay` path also leaves to its caller.
- **A `public init` on `StoryViewerView`.** The view was public and documented as the way to show a story, but its memberwise initialiser was internal, so no `UIHostingController` outside this package could actually construct one — the story path did not work from UIKit at all, whatever the README said. Its parameters and their meanings are unchanged; `onClose` is documented as the caller's cue to take the viewer off screen, because the view does not dismiss itself.
- **`BannerPresenterTests`, `NpsPresenterTests` and `BannerDisplayViewModelTests`**, driving each presenter through the display-controller singleton its production publisher comes from, with a `BannerTracker` spy in place of `RelevaClient` so no test performs network I/O. They cover: a popup reaching the screen as an `.overFullScreen` hosting controller with its impression counted; a popup and a flyout arriving together sharing one presented controller and counting two impressions; a bar banner going into a child view controller rather than a modal; a static banner being neither shown nor counted; the presentation target being the frontmost modal rather than the host underneath it; dismissing a popup, a flyout or a bar reporting `bannerClose`, taking a bar out of the stack and dropping a popup or flyout from the view model immediately; `stop()` not putting anything back on screen, removing the bar slots and ignoring later banners; the same banner re-delivered after a `stop()` / `start()` round trip not being counted a second time, since `viewModel.stop()` leaves `displayedBanners` populated; and for NPS, a survey presented as a `.pageSheet`, a second survey ignored while one is on screen, and a stopped presenter leaving no survey other than the one that was already up — which is what both the banner and NPS `stop()` cases assert, since whether the reference is released at once or held until UIKit confirms the dismissal is a branch of the source that this test host cannot pin down either way. What they deliberately do **not** assert on is UIKit having *finished* a presentation or a dismissal: modal transitions never complete in xcodebuild's generated SPM test host, which has no scene manifest and therefore no `UIWindowScene`, so `present`'s and `dismiss`'s synchronous bookkeeping is observable there but the transition that follows either is not, and neither presenter's dismiss-completion cleanup is exercised as a result. `PresentationTestSupport.makeVisibleWindow` documents that boundary in full.

### Changed

- **The popup, flyout and bar chrome moved out of `BannerDisplayModifier` into an internal `BannerChrome`.** The modifier's `body` still assembles the same `ZStack`, but the views themselves are now static `@ViewBuilder` functions the presenter calls too — the alternative was a second renderer for the UIKit path, which is exactly how the two paths would start reporting different impressions and drawing different close buttons. The extracted code is unchanged apart from `bar` taking the safe-area inset it needs as a parameter, because the presenter's bars are already inside the safe area and the modifier's overlay bars are not. `BannerDisplayModifier`'s own signature and behaviour are untouched, as is `View.bannerDisplay(client:targetSelector:onLinkTap:)`; this release is additive for every existing SwiftUI integration.
- **`BannerDisplayViewModel.start` now takes a `BannerTracker` and an `overlayOnly` flag.** `BannerTracker` is a new internal protocol with the two methods banner display calls on `RelevaClient` (`bannerImpression`, `bannerAction`), which `RelevaClient` conforms to in an empty extension — its public surface is unchanged. It exists because `RelevaClient` builds its own `NetworkService` over `URLSession.shared` and has no injection point, so a test handing one to a view model or presenter would perform real network I/O. `overlayOnly` is what `BannerPresenter` passes: static and replace banners are laid out inline in the host's own content, which a presenter has nowhere to put, so they are dropped in `shouldDisplay` — that is, *before* `trackImpression`, not after, since counting an impression for a banner that is never drawn would be a false report. The SwiftUI modifier passes neither flag and behaves as before.
- **`NpsSurveyView` takes an `onClose` closure instead of reading `@Environment(\.dismiss)`.** `dismiss` only knows how to close a SwiftUI presentation, so the skip button and the two-second auto-dismiss after a thank-you did nothing when the view was hosted in a `UIHostingController` the presenter had presented. The modifier passes a closure that clears its `sheet(item:)` binding, which is what `dismiss` was doing there; the presenter passes one that dismisses the controller. `NpsSurveyView` is internal, so this is not a public API change.

### Known limitations

- `BannerPresenter.stop()` leaves the view model's banner state as it was, so a later `start()` re-presents whatever was on screen without a second impression — the same behaviour the SwiftUI modifier's `@StateObject` already has across `onDisappear`, now stated on `stop()`'s doc comment. There is no `deinit` fallback: a presenter released while started (a host deallocated without a matching `viewWillDisappear`, or an app that forgets `stop()`) leaves any presented overlay on screen with nothing left to dismiss it — call `stop()` to avoid that. A `stop()` whose own dismissal UIKit declines, reachable when the host is popped from a navigation stack during the overlay's brief `.crossDissolve`, ends the same way if the presenter is never started again: `stop()` cancels the banner subscription before it dismisses, so only a later `start()` on that same presenter picks the overlay back up. A pop is the route rather than a host dismissal because a pop is not itself a dismissal, so it is not refused mid-transition the way that dismiss was, and because the overlay is presented from a context above the popped host — typically the `UINavigationController` — so it outlives the host the presenter went down with.
- Dismissing the overlay dismisses via `presentingViewController`, so anything the host app itself presented above the banner goes down with it — the standard trade-off of that approach, now called out at the call site rather than only implied.
- A `present` that UIKit declines rather than honours — it only logs — reaches the screen when the next banner or survey event arrives, not immediately. That is reachable when the frontmost controller's own transition is still in flight, for example during a fast tab switch. Neither presenter keeps a timer or a retry budget for it: both read their state back from UIKit on every reconcile, so an unpresented controller is dropped and re-presented at the next event, and anything sooner would mean waiting out an animated transition that no test in this package can exercise.
- A declined *dismissal* in `NpsPresenter` — the sheet is still `isBeingPresented` when `close` runs, reachable via `stop()` on a fast tab switch or a skip tapped during the sheet's own slide-up — is not retried the way a declined dismissal in `BannerPresenter` is: `present`'s guard treats `surveyController` as still on screen and returns, so every later survey in the session goes unshown until the user swipes the orphaned sheet away themselves. `BannerPresenter` avoids this for a dismiss declined *while it is running* — its `reconcile` re-issues that dismiss on the next banner event — and nothing plays that role for NPS in this release. A dismiss declined by `BannerPresenter.stop()` itself has no such recovery either, since `stop()` cancels the subscription first; that is the `stop()` case in the first bullet above rather than a difference between the two presenters. The same guard also drops a survey that arrives during an *ordinary* dismissal, not only a declined one — `presentingViewController` stays non-nil for the whole of the dismissal transition, `npsPublisher` is a `PassthroughSubject`, and the dismiss completion does not look for a pending survey, so that event is lost rather than deferred. That case is self-limiting, which is the material difference: `surveyController` is clear by the time the next survey arrives, so only the survey inside the transition window goes unshown.
- The iOS 15 bar-height fallback measures with `sizeThatFits(in:)` in the same run-loop turn the banner change was observed. Whether that sees the new content or the previous turn's needs a simulator to observe and is not verified here, consistent with this work originating on Linux with no Swift toolchain.

## [4.1.0] - 2026-08-11

### Added

- **SwiftLint now runs in CI, as a gate.** `.swiftlint.yml` has switched on 22 opt-in rules for a long time, but nothing ever executed it — `make lint` needs macOS and the workflow never called it. A new `SwiftLint` job in `.github/workflows/ci.yml` installs a pinned SwiftLint (0.65.0) from its GitHub release and runs `swiftlint lint`. It is a separate job from `iOS build and test`, so a lint failure and a compile failure can never be mistaken for one another and neither hides the other, and it touches neither the `.spm` package cache nor the package graph. `strict: true` is now set in `.swiftlint.yml` rather than passed as a `--strict` flag, so `make lint` cannot drift into being more lenient than CI. SwiftLint is *not* preinstalled on the `macos-latest` runner image, hence the explicit pinned install rather than relying on the image.

### Fixed

- **Every force-unwrap and force-cast in `Sources/` is gone.** All twelve force-unwraps were the `x != nil && x!` shape — the bang guarded by a `!= nil` test in the same short-circuiting expression, so none of them could actually trap — and they are now the `??` idiom this codebase already used elsewhere: `(price ?? 0) > 0`, `!(imageUrl ?? "").isEmpty`, `(query ?? "").isEmpty`. `NpsManagerService.initialize` needed more than a substitution: `if self.suppressedThisSession || config == nil { return }` followed by `config!` became a single `guard !self.suppressedThisSession, let config = config else { return }`, the shape already used twice in that file. `CustomField.toDict()`'s `values as! [Date]` is now a conditional cast kept alongside its `T.self == Date.self` type test — the test still matters because array casts are element-wise, so an empty `[T]` casts to `[Date]` for any `T`, not just `T == Date`. No public signature changed and no payload changed.
- **`DesignRendererParsingTests`' 4-member helper tuple is a named `RGBAComponents` struct**, clearing the one `large_tuple` violation SwiftLint reports at error severity. The `components.red` / `.green` / `.blue` / `.alpha` call sites are unchanged. `DesignRenderer.parseBackgroundImage`'s 3-member return tuple is also a `large_tuple` violation, but it is public API, which this release does not change; it carries a targeted `swiftlint:disable:this` recording that reason.
- **The three force-unwraps in `Tests/` use `try XCTUnwrap`**, which this suite already prefers: `json.data(using: .utf8)!` in two `RelevaResponseTests` cases, and `SessionServiceTests`' `UserDefaults(suiteName:)!`, whose `setUp` becomes the `setUpWithError() throws` that `StorageServiceTests` and `SessionTests` already use for exactly this construction.

## [4.0.0] - 2026-08-11

### Changed

- **BREAKING: the open-ended JSON in the response models is now typed `JSONValue` instead of `[String: Any]`.** The affected properties are `InboxMessage.design`, `BannerResponse.cssStyles` / `.design` / `.meta`, `StorySlideResponse.design`, `ProductRecommendation.custom` / `.data` and `RecommenderResponse.meta` — every field whose shape the API, not this SDK, decides. `Any` cost two conformances at once: the enclosing types could not be `Sendable`, so no response could cross a concurrency boundary without an `@unchecked` escape hatch; and they could not be `Codable`, which is why the standard decoders dropped those fields outright (see below). Every converted type now declares `Sendable`, and only `Sendable` — `Equatable` is derivable on all of them as of this change, but nothing in the SDK compares whole models, and `RelevaResponse.==` is left exactly as it was rather than tightened into a synthesized one. `JSONValue` is a public recursive enum with `null` / `bool` / `int` / `double` / `string` / `array` / `object` cases, conforming to `Codable`, `Hashable` and `Sendable`. `int` and `double` are deliberately separate cases rather than one numeric case: a single `Double` would re-encode a JSON `3` as `3.0`, which is a silent wire-format change for anything that reads a payload and writes it back. Reads use accessors of the matching name (`stringValue`, `intValue`, `objectValue`, …) plus `subscript(String)` and `subscript(Int)`, so a design lookup collapses from a chain of `as? [String: Any]` casts to one optional chain. `JSONValue` is `ExpressibleBy{String,Integer,Float,Boolean,Array,Dictionary}Literal`, so dictionary literals still build a design without annotation; it is deliberately **not** `ExpressibleByNilLiteral`, which would make `parseColor(nil)` ambiguous between `JSONValue.null` and the absent optional. The `from(dict:)` factories still take `[String: Any]` and `toDict()` still returns it — they now bridge at the boundary via `[String: JSONValue](any:)` and `.anyValue` — so `InboxService`'s `JSONSerialization` round-trip and the persisted inbox state are unchanged on disk. The bridge maps numbers back to `NSNumber` so the factories' existing `as? NSNumber` / `as? Bool` reads see exactly what `JSONSerialization` gave them before, and it checks `CFGetTypeID(number) == CFBooleanGetTypeID()` on the way in, because a `CFBoolean` is otherwise indistinguishable from the numbers 0 and 1 once bridged to `NSNumber`. The README gains a "Migrating to 4.0.0" section with the old→new type of every changed property. The request payload is untouched: nothing the SDK sends changed, and `PrivacyInfo.xcprivacy` is unchanged because no data this SDK collects or transmits changed.
- **`RelevaResponse` now has one decoding path.** `init(from:)` decoded only the `Codable`-compatible fields, set `stories = []` and `nps = nil`, and `print`ed a warning naming `from(jsonData:)` as the method to call instead — so a plain `JSONDecoder().decode(RelevaResponse.self, from:)`, which is what any consumer would reach for and what `Codable` conformance advertises, silently returned half a response. `from(jsonData:)` in turn parsed banners, stories and NPS out of a *separate* `JSONSerialization` pass and merged them over a second, full `JSONDecoder` run, so every response was parsed twice and the two paths could disagree. Both are gone: `init(from:)` decodes those three keys as `JSONValue` and hands them to the same `from(dict:)` factories, and `from(jsonData:)` is now a one-line `JSONDecoder().decode(...)` kept for source compatibility. This also retires the internal `RawJSON` helper, whose only purpose was decoding banners into `Any`. Decoding is now complete, but `encode(to:)` is unchanged and still writes only `recommenders` and `push` — that asymmetry is intentional (these three fields are read-only API payloads the SDK never re-encodes) and is documented on the type and in the README rather than closed in this release.
- **BREAKING: `PushRequest` and the three tracking requests are `Sendable` value types.** `PushRequest` was a class that accumulated its payload in a `private var request: [String: Any]` — the last `[String: Any]` stored property left in `Sources` — and `ScreenViewRequest` / `SearchRequest` / `CheckoutSuccessRequest` were subclasses that applied themselves to `self` inside their own `init`, which is what forced `PushRequest` to stay non-final and kept the whole family off `Sendable`. All four are now structs. `PushRequest` holds its page context as `[String: JSONValue]`, but the product, the custom events and the page filter stay typed as `ViewedProduct`, `[CustomEvent]` and `AbstractFilter`, with `toDict()` still calling their own `toDict()` verbatim; routing those through `JSONValue` too was rejected because `JSONValue(any:)` normalises a whole-number `Double` to `.int`, so a `CartProduct.quantity` of `2.0` or a `CustomField<Double>` value would have started going out as `2` — exactly the silent wire-format change the separate `int` case exists to prevent. Nothing the SDK sends changed. The fluent builders keep their names and read identically in a chain, but each now returns a modified copy rather than `self`, and they are deliberately **not** `@discardableResult`: under value semantics a discarded result is an edit that was dropped, so a statement-style call is now a compiler diagnostic instead of an attribute silently missing from the payload. The three tracking requests no longer inherit; they conform to a new `PushRequestConvertible` protocol — a `pushRequest` that builds the payload plus a `validate()` requirement with a default implementation — and keep their `let` fields, their computed `orderId` / `orderValue` / `itemCount` and their `static` factories unchanged. `RelevaClient.push` (the completion-handler form, the private `incrementViews:` form and the `async` form) takes `any PushRequestConvertible` instead of `PushRequest`, so every `push` call site in `Sources` and every one documented in the README compiles unchanged — including one holding the request as the protocol type itself, such as a request queue or a `-> PushRequest` factory, which a generic `<Request: PushRequestConvertible>` parameter would have rejected outright, since Swift existentials don't self-conform. Converting at the call site instead — `push(request.pushRequest)` — was rejected for pushing that noise into every caller, consumers' included. `validate()` is a protocol *requirement* rather than only an extension member so that `SearchRequest`'s empty-query check and `CheckoutSuccessRequest`'s paid-cart check are still reached when the caller holds a `PushRequestConvertible`, which is the dynamic dispatch their `override` used to provide. Getting to `Sendable` also meant declaring it on everything the four hold: `Cart`, `CartProduct`, `ViewedProduct`, `CustomEvent`, `CustomEventProduct`, `CustomFields`, `CustomField` (conditionally, `where T: Sendable`, rather than constraining the generic parameter and changing its public signature), and the `AbstractFilter` protocol along with `FilterOperator`, `FilterAction` and `NestedFilterOperation` — a stored `AbstractFilter?` is only `Sendable` if the protocol refines it, and implicit inference does not apply to `public` types. Two dead branches went with the rewrite: `validate()` threw on an empty `events` array, which `customEvents([])` can never leave behind, and it contained an `if request["product"] != nil { }` with an empty body. Swift 6 language mode is **not** enabled by this change, and no measurement of its effect on strict-concurrency diagnostics is claimed. `PrivacyInfo.xcprivacy` is unchanged, because it describes the data transmitted and the payload is byte-identical.
- **`PushRequestTests` goes from 26 cases to 27 and keeps every assertion that still has a subject.** Two cases called a builder as a bare statement and now keep the returned copy — one binds the cleared request, the other folds the two calls into the chain it was already testing; the payload they assert on is unchanged. The one case that could not survive is `testBuildersReturnTheSameInstanceSoChainingAndStatementsAgree`, whose whole point was `XCTAssertTrue(returned === request)` — reference identity is not something a struct has, and the statement-style half of it is now a compile error rather than a behaviour to pin. It is replaced by two cases covering what value semantics promise in its place: a builder leaves its receiver untouched, and two chains branching off the same request do not see each other's page keys. `PushPayloadIdentityTests` needed no change at all, since it works on the raw dictionaries at the `NetworkService.buildPushPayload` seam, which is the strongest available statement that the wire format did not move.
- **BREAKING: `DesignRenderer`'s parsing helpers take `JSONValue?` rather than `Any?`.** `parseColor` is the one whose shape changed rather than just its parameter type: it is now `parseColor(_ value: JSONValue?)` for a value out of a design, plus `parseColor(css: String?)` for the colours that arrive already typed as `String` (story progress indicators, NPS appearance). Two overloads with the same argument label would make the pinned `parseColor(nil)` case ambiguous, so the string form takes an argument label instead. The 39 existing `DesignRendererParsingTests` are unchanged apart from dropping `as [String: Any]` coercions that no longer typecheck; none of their assertions were weakened.

### Fixed

- **`RecommenderResponse.meta` and `ProductRecommendation.custom` / `.data` were unconditionally discarded.** Their `init(from:)` assigned `nil` with a comment saying `[String: Any]` cannot be decoded by `Codable`, and `encode(to:)` skipped them with a matching note, so a caller reading a recommender's `meta` or a product's `custom` fields always got `nil` no matter what the API sent. They now decode and re-encode as `JSONValue`. Each field decodes with `try?`, not `try`, so a value of the wrong shape (`"meta": []` from a backend that serialises an empty map as an empty array, for instance) degrades to `nil` for that field rather than failing the whole `RelevaResponse` — matching the tolerance `RelevaResponse.decodeObjects` already applies to `banners`/`stories`/`nps`, and matching this field's own behaviour before this release.
- **`JSONValue(any:)` silently nulled two edge cases.** An already-typed `[String: JSONValue]` (or any `JSONValue`) passed to the public `init(any:)` matched `Any` and fell through to the "unrecognised → `.null`" default, nulling every leaf instead of passing the value through; a `JSONValue` short-circuit case now catches it first. Separately, `anyValue` mapped a non-finite `.double` (`.nan`/`.infinity`) straight to `NSNumber`, which fails `JSONSerialization.isValidJSONObject` — reachable only via a hand-built literal, not decoding, but `InboxService` serializes this output with `try?`, so it would have raised an uncatchable Objective-C exception rather than a Swift error; non-finite doubles now map to `NSNull`.

### Added

- `JSONValueTests`, covering the number fidelity that motivated the separate `int` case (a decode→encode round-trip is byte-compared against the original text, including the case where a whole-number `Double` in the source normalizes to `.int` and loses its `.0`), the accessors returning `nil` for a mismatched case rather than coercing, the subscripts returning `nil` rather than trapping on a type or index mismatch, the `JSONSerialization` bridge in both directions — including that a JSON boolean does not come back as the number 1, that a `JSONValue` passed into `init(any:)` by mistake passes through unchanged instead of being nulled, and that a non-finite `.double` becomes `NSNull` in `anyValue` so the bridge output always passes `isValidJSONObject`, which is what `InboxService` relies on when it persists inbox state.
- A `RelevaResponseTests` case pinning that plain `JSONDecoder` decoding now sees banners, stories and NPS, which is the regression guard on the hole described above.
- `RecommenderResponseTests` coverage that `meta` / `custom` / `data` survive a decode and a re-encode, replacing the three tests that pinned the old drop-on-decode behaviour, plus two cases pinning that a non-object `meta`/`custom`/`data` decodes to `nil` rather than throwing.
- A `RelevaResponseTests` case pinning the same tolerance one level up: a wrong-shape recommender `meta` degrades to `nil` for that field alone, and banners and NPS in the same envelope still decode — the failure mode the `try?` change actually guards against, not just the field-level effect.
- `TrackingRequestConversionTests`, twelve cases over `ScreenViewRequest`, `SearchRequest` and `CheckoutSuccessRequest`, which had no tests of their own before this release despite being what three of the five `track*` methods construct, plus the cart and wishlist auto-syncs. Moving their `init` side effects into a computed `pushRequest` is the part of this change with no existing guard, so the suite pins what each puts under `page` — including `SearchRequest`'s `filter` and `blocks` branches and the empty-array (as opposed to `nil`) `productIds` branch, which convert through the same `!isEmpty` guard as the `nil` case but are a different branch — that an all-nil `ScreenViewRequest` — the shape `RelevaClient` uses to sync a cart change without inflating the view counter — still converts to an empty page and sets no cart of its own, that a `CheckoutSuccessRequest` leaves its cart on the request for the context builder rather than in the payload, that a search with no results omits `ids` instead of sending an empty array, that `SearchRequest`'s and `CheckoutSuccessRequest`'s own `validate()` rules are still reached through a `PushRequestConvertible` rather than being shadowed by the protocol's default implementation, and that `RelevaClient.push` itself actually accepts all four concrete types held together as `any PushRequestConvertible` in one array — the case that exercises `push`'s existential parameter rather than only the types that satisfy it.

## [3.1.2] - 2026-08-11

### Fixed

- **Firebase 12 consumers could not resolve this package at all.** The `firebase-ios-sdk` dependency was declared as `from: "11.15.0"`, and `from:` is shorthand for `.upToNextMajor(from:)` — `>= 11.15.0, < 12.0.0` — so an app that declares `firebase-ios-sdk` itself (which the README now tells integrators to do) on any 12.x version got an unsatisfiable dependency graph, not a warning. The requirement is now the explicit range `"11.15.0"..<"13.0.0"`, so Firebase 11 and 12 both resolve. The alternative, moving the floor to `from: "12.0.0"`, was rejected: this package's floor was only raised to 11.15 in `[3.0.0]`, and nothing here needs Firebase 12 — the sole Firebase API it compiles against is `Messaging.serviceExtension().populateNotificationContent(...)` in `RelevaNotificationExtension`, which is unchanged across both majors (`RelevaSDK` itself imports no Firebase module; the `Messaging.messaging()` mentions in `RelevaClient` are doc comments about what the host app must wire up). No public API and no behaviour changes, and the target-level `.product(name: "FirebaseMessaging", ...)` declarations needed no edit — a product dependency carries no version of its own.

### Changed

- **The README no longer names a single Xcode floor**, because with two Firebase majors in range there isn't one: SPM resolves the newest `firebase-ios-sdk` a consumer's own constraints allow, and Firebase raises its toolchain floor over time, including within the 12.x series. Requirements now refers the reader to Firebase's own iOS release notes for the floor of the version they land on, and records that capping to `"11.15.0"..<"12.0.0"` remains a supported way to stay on Xcode 16.2. The one toolchain pair either file still states is `firebase-ios-sdk` 11.15 needing Xcode 16.2, which is safe to write down because 11.15 is a frozen release; Firebase's floors for the *active* 12.x series are deliberately left to the release notes, since those move on Firebase's schedule rather than this package's. The iOS floor is unaffected — `firebase-ios-sdk` 12.x declares iOS 15, the same as this package. The Installation snippets widen to the same range for the dependency the integrator declares themselves, since `from: "11.15.0"` there resolves fine but silently pins them to Firebase 11.

## [3.1.1] - 2026-08-11

### Fixed

- **A data race in `NetworkService.sendEngagementEvents`.** The fan-out over the deduplicated callback URLs tracked its outcome in a `var allSucceeded` captured by every `URLSession` completion handler, and those handlers run concurrently on the session's delegate queue, so N callbacks wrote the same variable with no synchronisation. Only `false` was ever written, and `DispatchGroup`'s `leave()`/`notify()` pair orders the final read, so the observed result was usually right — but unsynchronised concurrent writes are undefined behaviour under the language memory model regardless, and Swift 6's strict concurrency rejects them outright (`mutation of captured var 'allSucceeded' in concurrently-executing code`). The flag now lives in a small `NSLock`-guarded `CallbackOutcome` object rather than being fixed by annotating the race away with `nonisolated(unsafe) var allSucceeded` or a bare `@unchecked Sendable` on the old captured `var`. `CallbackOutcome` itself is `@unchecked Sendable`, which is the correct and separate use of that conformance: every access to its state already goes through the lock, so the annotation states real synchronisation instead of suppressing the compiler's check for the absence of any — needed because `URLSession`'s completion handler is `@Sendable`, so capturing a non-`Sendable` type there is itself a strict-concurrency error even after the lock is in place. Behaviour is unchanged: the completion still yields `.success(true)` only when every callback succeeded and `.failure(.networkError("Failed to send some events"))` otherwise, on the main queue, once.

### Added

- **Coverage for `sendEngagementEvents`' failure path**, which had none: one callback failing at the transport level, one returning a >= 400 status, several failing at once (the concurrent-write path the race lived on, which also pins that a failing callback does not stop its siblings), an unparseable callback URL being skipped while the rest of the batch still fires, and a batch of nothing but unparseable URLs still completing exactly once — `group.notify` with no `enter()` fires immediately, and the tests' expectations reject over-fulfilment, so a second completion call fails them. The existing dedup test already covered the all-succeed case.

### Changed

- **The eight sub-second inverted expectations in `StoryManagerServiceTests` and `NpsManagerServiceTests` are now deterministic barriers.** They assert an event does *not* arrive, so a timeout can only get less reliable as the runner gets slower — a wrongly-published event landing at 0.4 s passes a 0.3 s window — while costing 3.8 s of every run. Story publication is synchronous when `initialize(...)` is called on the main thread, as XCTest calls it, so those tests now assert directly on what was received. NPS publication is asynchronous along a fixed path (the manager's serial queue, the main queue, the `triggerDelaySeconds` timer, then those two again), so those tests send a marker down the same path and wait for it: every stage is FIFO, and the marker's own timer is scheduled with the same delay as the trigger under test, so when the marker lands, a survey that was going to be published already has been. `NpsManagerService` gains an internal `drainPendingWork(_:)` test seam for this rather than widening `queue` itself to `internal`; `queue` stays `private`, so the module keeps the compiler-enforced guarantee that `NpsManagerService` is the sole enqueuer onto it. The one thing neither form can observe is a trigger whose own delay is still counting down (the two `testDispose` cases, at 60 s), and each says so at the assertion.
- `StoryManagerServiceTests.testDeduplication` loses a fake assertion along with its sleep: the `noMore` inverted expectation it created had no sink attached, so nothing could ever fulfil it and the wait was a 0.3 s sleep that would have passed whatever the code did. The real check is the received-story assertion beside it, which now also pins that the story was published at all.

## [3.1.0] - 2026-08-11

### Added

- **An Apple privacy manifest** at `Sources/RelevaSDK/PrivacyInfo.xcprivacy`, declared as `resources: [.copy("PrivacyInfo.xcprivacy")]` on the `RelevaSDK` target so it reaches the built product rather than only the repository. Without it, an app embedding this SDK cannot satisfy Apple's required-reason API rules at submission. It declares `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` (`StorageService` reads and writes its own `rlv_`-prefixed keys in `UserDefaults.standard` — the suite is `.standard` because `RelevaClient` calls `StorageService()` with no argument, not because `init(userDefaults:)` forbids one, so `1C8F.1` would have to join the reasons if that call site ever passed an App Group suite; `C56D.1` does not apply either way), and six collected data types, all marked `Linked` and none marked `Tracking`: User ID (`profileId`), Device ID (`deviceId`, the FCM push token, and the session ID — a fresh UUID minted on every cold start and never read back on the next launch, so it identifies a session rather than the device), Product Interaction (screen and product views, cart, wishlist, custom events, banner/story/NPS impressions and clicks), Search History (`trackSearchView(query:)`), Purchase History (`trackCheckoutSuccess`) and Other User Content (the free-text `comment` on `submitNpsResponse`). The five behavioural types carry `ProductPersonalization` + `AppFunctionality` + `Analytics` as purposes (Analytics signed off by Releva on 2026-08-11: Customer Insights — RFM scoring, cohort analysis, funnels, audience performance — is built on exactly these identifiers and events); Other User Content carries `AppFunctionality` alone, because the NPS free-text comment is read individually by a marketer rather than aggregated into an audience measure. Email address, phone number, name and physical address are deliberately **not** declared — the `[2.0.0]` entry below removed the only API that accepted contact details, so declaring them would make every host app's App Store disclosure wrong. `NSPrivacyTracking` is `false` and `NSPrivacyTrackingDomains` is empty; the latter is not an oversight, because the OS blocks requests to every domain listed there for users who decline the App Tracking Transparency prompt, and none of the hosts the SDK talks to is an ad network or tracking host (its own API endpoint — `<realm>.releva.ai` by default, or whatever the public `RelevaConfig.customEndpoint` points at — plus, in the extension, the attachment URL carried in the push payload). `RelevaNotificationExtension` gets no manifest of its own: it uses no required-reason API and collects nothing in its own right.
- `PrivacyManifestTests`, which reads the manifest out of the resource bundle it actually ships in and pins that it parses as a plist, that the `UserDefaults` reason is exactly `CA92.1` and that no other required-reason category is declared, that the six collected types are present with `Linked` / `Tracking` / `Purposes` exactly as above, that `NSPrivacyTracking` is `false` and `NSPrivacyTrackingDomains` is still empty, and — as a regression guard on the v2.0.0 promise that contact details never leave the client — that no contact-information type (including physical address) is declared. A plist typo is otherwise invisible until App Store review.
- A README "Privacy Manifest" section covering what the manifest declares and, at equal length, what it does **not** do for the integrator: it does not fill in App Store Connect's App Privacy details, does not cover the app's own required-reason API use, does not describe whatever the app chooses to put in custom fields, and does not cover Firebase.

### Changed

- Adding a resource to the `RelevaSDK` target makes SwiftPM generate a `RelevaSDK_RelevaSDK.bundle` and a `Bundle.module` accessor for that target. This is additive for consumers of both library products. `Bundle.module` is internal to the target it is generated for, and therefore unreachable from the test target even under `@testable import`, which is why the new internal `PrivacyManifest.url` exists inside `RelevaSDK`.

## [3.0.0] - 2026-08-10

### Removed

- **BREAKING — CocoaPods support removed; Swift Package Manager is now the only distribution channel.** `RelevaSDK.podspec` is deleted. The pod was never published to the CocoaPods trunk; the only way to consume it was a local-path `Podfile` entry (`pod 'RelevaSDK', :path => '../sdk-swift'`) against a clone of this repository, and no tagged release ever shipped that path — the last tag is `v1.0.4`, predating it. This is a major bump because the break is a source break, not merely a packaging one: under CocoaPods the root spec and the `NotificationExtension` subspec compiled into a single `RelevaSDK` module, so an extension that builds today against `import RelevaSDK` no longer compiles. **Migration:** remove the `RelevaSDK` / `RelevaSDK/NotificationExtension` entries from your `Podfile`, run `pod install`, then add `https://github.com/Releva-ai/sdk-swift.git` as a Swift package dependency and attach the `RelevaSDK` product to your app target and the `RelevaNotificationExtension` product to your Notification Service Extension target. Under SPM the extension base class lives in its own module, so `NotificationService.swift` must `import RelevaNotificationExtension` instead of `import RelevaSDK`. If your app also calls `Messaging.messaging()` directly (see the README's push setup), you now need to declare `firebase-ios-sdk` as a package dependency of your own app too — see `### Changed` below and the README Installation section.
- `Package.resolved` is no longer committed (it is now gitignored): it pinned Firebase 10.29.0, and for a library package it is not consulted by downstream consumers.

### Changed

- Raised the `firebase-ios-sdk` floor in `Package.swift` from `10.0.0` to `11.15.0`, which is what the removed podspec required (`Firebase/Messaging ~> 11.15`) and therefore what integrations were actually building against. This is a floor raise across a Firebase major version, not a cost-free bump: an app still pinned to Firebase 10.x that also declares `firebase-ios-sdk` directly (now necessary per the README) will hit a resolution conflict, not a silent upgrade, until it moves to 11.x too — see [Firebase's own iOS SDK release notes](https://firebase.google.com/support/release-notes/ios) for that migration (it requires Xcode 16.2+, which the Requirements section of the README now states). Firebase 11.15.0's own manifest declares an iOS 12 platform floor, below this package's iOS 15 floor, so there is no platform conflict with this package itself.

### Added

- **iOS CI.** `.github/workflows/ci.yml` runs on `macos-latest` for pull requests and pushes to `master`: builds the aggregate `RelevaSDK-Package` scheme (both library targets) for `generic/platform=iOS`, then runs the test suite on an iOS simulator resolved at runtime from the runner image. The scheme name and simulator are both discovered at runtime (`xcodebuild -list -json`, `xcrun simctl list devices`) rather than hardcoded.
- A test (`SDKVersionChangelogTests`) that pins `SDKVersion.current` against the top `CHANGELOG.md` heading, so CI now fails if the version constant and this file drift apart, as they did between `[2.0.0]` and the podspec.
- **Unit coverage for the request/response and storage layers**, 196 new tests across seven files: `FilterSerializationTests` (the encoded JSON shape of every `Filter` operator, nested AND/OR groups, value coercion), `PushRequestTests` (payload construction across the `PushRequest` builders and factories, alongside the existing `PushPayloadIdentityTests`), `NetworkServiceTests` (request construction, base-URL precedence between realm / `customEndpoint` / `setEndpointOverride`, headers, and success/error mapping, asserted against a `URLProtocol` stub — no test performs real network I/O), `StorageServiceTests` (per-key round-trips, overwrites, absent-value defaults and clearing, against an injected `UserDefaults` suite rather than `.standard`), `RecommenderResponseTests` (`ProductRecommendation` / `RecommenderResponse` decoding of realistically shaped payloads including nulls, missing optionals and unknown keys), `SessionTests` (`Core/Session.swift`'s 24-hour window and `SessionManager` persistence) and `DesignRendererParsingTests` (the pure colour/dimension/inset/HTML parsing helpers).
- **Code coverage in CI.** The test step now passes `-enableCodeCoverage YES -resultBundlePath TestResults.xcresult`. `scripts/coverage.sh` prints per-target and per-file line coverage from `xcrun xccov view --report --json` and fails if line coverage drops below a 27.0% floor (the suite measures 27.74%); both the CI workflow and `make test` call the same script, and the floor lives in one place inside it so the two callers cannot drift apart. The report is narrowed to this package's own shipped targets: `-enableCodeCoverage` instruments the whole build, so the raw xccov report also covers the Firebase dependency, and the test targets are excluded too. The coverage step and a zipped `TestResults.xcresult` upload both run with `if: !cancelled()`, so a failing test run still reports a number and leaves the per-test failure detail downloadable, without also spending runner time on a cancelled one.
- **A `Makefile`** with `build`, `test` and `lint` targets that wrap the same commands CI runs. `build` and `test` refuse to run off macOS with `iOS builds require macOS with Xcode; CI runs these on macos-latest`; there is deliberately no Docker or Linux-toolchain path.

### Fixed

- Corrected the repository URL in the README installation instructions and the Support section: the previously documented `github.com/releva-ai/releva-ios-sdk.git` does not exist, the package lives at `github.com/Releva-ai/sdk-swift.git`.
- The README's push-notification setup snippet calls `Messaging.messaging()` but only imported `UserNotifications`, so it did not compile as written; it now imports `FirebaseMessaging` too. The logout snippet in the profile-ID section, which makes the same call, now notes the same requirement.

## [2.0.0] - 2026-07-17

### Changed

- **BREAKING — profile attributes removed from the public API.** `trackCheckoutSuccess(...)`, `CheckoutSuccessRequest` (including its `withUserInfo`, `complete`, and `guestCheckout` factories, the `hasUserInfo`/`isRegisteredUser` properties and the email-format validation) and the `PushRequest.profile(email:phoneNumber:firstName:lastName:registeredAt:)` builder no longer accept `email`, `phoneNumber`, `firstName`, `lastName` or `registeredAt`. The SDK now identifies users solely by the `profileId` set via `setProfileId(_:)`; contact details and other profile attributes are never sent from the client. **Migration:** drop these arguments; use `CheckoutSuccessRequest(orderedCart:screenToken:)` / `CheckoutSuccessRequest.minimal(orderId:products:)` and `trackCheckoutSuccess(orderedCart:screenToken:)`.
- Aligned the podspec version with the SDK version constant (both now `2.0.0`; the podspec previously lagged at `1.0.4`).

## [1.2.0] - 2026-03-19

### Added

- **Lifecycle-based session tracking.** New `SessionService` uses `UIApplication` lifecycle notifications to count sessions based on foreground/background transitions (>30s threshold). Each new session generates a fresh `sessionId`. Push payload now includes `device.sessions`, `device.views`, and `device.firstSeenAt`.

### Fixed

- **Banner text color ignoring content-level `color` property.** Text and heading elements in banner designs now correctly read the Unlayer `color` field, with fallback to `textColor` then body default. Previously only `textColor` was checked, causing content with explicit `color` (e.g. white text on dark background) to render in the body default color (black).

## [1.1.0] - 2026-03-17

### Added

- **NPS Surveys** - Full NPS survey support with server-driven UI
  - `NpsConfig`, `NpsFollowUp`, `NpsThankYou`, `NpsAppearance`, `NpsTrigger` models
  - `NpsManagerService` for trigger evaluation (customEvent, appOpen, sessionCount, screenView)
  - `NpsDisplayController` for reactive NPS event streaming via Combine
  - `NpsDisplayView` SwiftUI view modifier with 3-step survey flow (score → follow-up → thank you)
  - Dark mode support, server-driven colors, button styles (pill/rounded/square)
  - Session-scoped suppression and cancel event support
  - `submitNpsResponse()` method on `RelevaClient` with silent retry
  - `trackEvent()` for firing NPS custom event triggers
  - `setAppVersion()` for NPS server-side version filtering

- **Stories** - Instagram/Facebook-style full-screen story viewer
  - `StoryResponse`, `StorySlideResponse` models
  - `StoryManagerService` for trigger logic (immediately, delay, scroll, cart/wishlist changes)
  - `StoryDisplayController` for reactive story event streaming via Combine
  - `StoryDisplayView` SwiftUI view modifier with queue-based sequential presentation
  - `StoryViewerView` full-screen viewer with progress bars, auto-advance, tap/swipe navigation
  - Slide content rendered via `DesignRenderer` (reuses banner rendering infrastructure)
  - End behaviors: dismiss, loop, stayOnLast
  - `storyImpression()` and `storyAction()` tracking methods on `RelevaClient`

- **App Inbox** - Persistent in-app messaging with cursor pagination
  - `InboxMessage`, `InboxState` models
  - `InboxService` singleton (ObservableObject) with:
    - Cursor-based pagination (refresh, loadMore)
    - Optimistic updates with rollback (markAsRead, markAllAsRead, deleteMessage)
    - Local cache persistence via UserDefaults
    - Stale cache detection (auto-refresh after 5 minutes)
    - App lifecycle awareness (refresh on foreground resume)
    - Silent push sync via `handleSyncSignal()`
    - Message lookup by `inboxMessageId` for push notification routing
  - `InboxMessageView` SwiftUI view for rendering message content via `DesignRenderer`
  - Six inbox API endpoints: fetchMessages, fetchUnreadCount, markAsRead, markAllAsRead, delete, trackAction
  - `initializeInbox()` and `inbox` accessor on `RelevaClient`

- **Endpoint Override** - Runtime API endpoint override for local development
  - `setEndpointOverride(_ url: String?)` on `RelevaClient`
  - Takes precedence over both realm-based URL and config `customEndpoint`

- **Notification Enhancements**
  - `isRelevaMessage()` now uses prefix matching (`RELEVA_*`) to support `RELEVA_INBOX_SYNC`
  - Silent push `inbox_sync` signal triggers automatic inbox refresh
  - `navigate_to_parameters` JSON is parsed and forwarded for inbox message routing

- **Response Parsing**
  - `RelevaResponse` now includes `stories: [StoryResponse]` and `nps: NpsConfig?`
  - Stories and NPS initialized from push response alongside banners

## [1.0.4] - 2026-03-16

### Added

- Banner/in-app messaging support with full Unlayer design rendering
  - Popup banners (centered dialog with overlay, full-screen support)
  - Bar banners (top/bottom overlay with close button)
  - Flyout banners (side panel from left/right)
  - Static banners (inline with content: afterbegin, beforeend, afterend, replace strategies)
- `BannerDisplayController` for reactive banner event streaming via Combine
- `BannerManagerService` for banner trigger logic (immediately, delay, scroll, cart/wishlist changes)
- `DesignRenderer` for converting Unlayer JSON designs to native SwiftUI views
  - Supports: image, text, heading, button, divider content types
  - Color parsing (hex, rgba), dimension parsing, edge insets
- `BannerDisplayView` SwiftUI view modifier for easy integration
- `bannerImpression()` and `bannerAction()` tracking methods on `RelevaClient`
- Banner response parsing in `RelevaResponse` (supports `[String: Any]` design JSON)
- `.bannerDisplay()` view modifier for SwiftUI integration

## [1.0.3] - 2026-03-16

### Fixed

- Fix push notification click tracking not registering on the backend
  - Callback URL was being prepended with the SDK base URL, producing an invalid URL
  - Changed from POST with JSON body to a simple GET request, matching what the backend expects
  - Callback URLs are now fired directly using URLSession without auth headers

## [1.0.2] - 2025-12-09

### Changed

- Downgraded Firebase/Messaging dependency from ~> 11.0 to ~> 10.0 for better compatibility

## [1.0.1] - 2025-12-05

### Added

- Added `skipMergeWithPreviousProfileId` parameter to `setProfileId()` method for proper logout handling
  - When `true`, clears merge profile IDs (prevents merging logged-in user profile with anonymous profile)
  - When `false` (default), continues normal merge behavior
  - Maintains backward compatibility with existing code

### Fixed

- Fixed `ProductRecommendation.mergeContext` type handling to support mixed value types from API
  - Now properly handles cases where API returns integers, booleans, or other types in mergeContext
  - Automatically converts all values to strings while preserving data
- Fixed profile merge edge cases to ensure merge IDs are properly persisted

### Changed

- Enhanced debug logging for profile ID changes to show merge behavior

## [1.0.0] - 2025-10-22

### Added

- Initial release of Releva SDK for iOS
- User identification with device ID and profile ID
- Cart and wishlist management
- Screen view tracking
- Product view tracking
- Search tracking
- Checkout success tracking
- Custom event tracking
- Push notification support with rich media
- Engagement tracking (delivered, opened, clicked)
- Advanced filtering system (simple and nested filters)
- Session management with 24-hour expiration
- Offline support with event queuing
- Product recommendations API
- Async/await support for all API methods
- Notification Service Extension for enhanced notifications
- Swift Package Manager support
- CocoaPods support
- Comprehensive documentation and examples

### Technical Details

- Minimum iOS version: 15.0
- Swift version: 5.7+
- Firebase Messaging integration (optional)
- UserDefaults for local storage
- URLSession for networking

### Migration Notes

- This SDK is a native Swift port of the Flutter SDK
- Banner/in-app messaging functionality has been excluded
- Uses UserDefaults instead of Hive for storage
- Manual screen tracking required (no NavigatorObserver equivalent)
