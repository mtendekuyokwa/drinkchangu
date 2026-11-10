## 0.0.20+drinkchangu.1

* Vendored into Drinkchangu from 0.0.20. Every response map now carries the
  server's `code` (e.g. `POOL_FULL`) so apps can switch on it when `status` is 0.
  Adds `deleteWithAuthorizationWithObjectBody` for DELETEs that need a body.
  Worth upstreaming.


## 0.0.20

* Fixed `ImosysAPI` requests (get/post/put/patch/delete and multipart uploads) hanging indefinitely when the server is slow or unreachable — every request now applies a timeout (15s for JSON requests, 30s for uploads) so the existing `on TimeoutException` handling actually fires instead of the `await` never resolving
* Added `statusCode` to every response map returned by `ImosysAPI` methods, so callers can reliably detect auth failures (e.g. `responseMap['statusCode'] == 401`) without depending on the shape or wording of the response body
* Added an optional `timeout` parameter to every `ImosysAPI` method, so callers can override the 0.0.20 default (15s for JSON requests, 30s for uploads) on a per-call basis, e.g. for large uploads or known-slow endpoints
* Purely additive — existing call sites are unaffected and keep using the 15s/30s defaults

## 0.0.19

* Added widgets: `ImosysLoader`, `ImosysSnackbar`, `ImosysCard`, `ImosysBadge`, and `ImosysDivider`
* Added exports for all newly introduced widgets in `imosys_flutter_package.dart`
* Added theming primitives in `ImosysConfig`: `themeMode`, `isDarkMode`, `ImosysSemanticColors`, `ImosysSpacingScale`, `ImosysSpacingPreset`, and `space(...)`
* Updated defaults in `ImosysCard`, `ImosysBadge`, `ImosysDivider`, `ImosysLoader`, and `ImosysSnackbar` to use semantic colors, spacing presets, and dark mode-aware fallbacks
* Updated `ImosysButton`, `ImosysTextField`, and `ImosysDialogs` to use semantic color and dark mode-aware fallback behavior while preserving existing overrides
* Fixed `ImosysTextWidget` shadow logic so `hasShadow: false` correctly disables shadow

## 0.0.1

* This is the initial release of the imosys flutter project

## 0.0.2

* Added validation to ImosysTextField

## 0.0.3

* Added Text Styles for headers and body

## 0.0.4

* Added defaults for text fields

## 0.0.5

* Fixed defaults for text fields

## 0.0.6

* Fixed vertical padding for button

## 0.0.7

* Fixed ImosysAPI for post without authorization

## 0.0.8

* Added image and icon sizes for ImosysButton

## 0.0.9

* Added put with authorization in ImosysAPI

## 0.0.10

* Adjusted multipart to accept non string fields

## 0.0.11

* Added shadows to text

## 0.0.12

* Added onSubmitted, hint font options on Text Fields

## 0.0.13

* Fixed exports

## 0.0.14

* Added patch method in API calls

## 0.0.15

* Added patch for multipart API calls

## 0.0.16

* Added text alignment for buttons

## 0.0.17

* Added delete with Authorization

## 0.0.18

* Added ability to turn off logging
