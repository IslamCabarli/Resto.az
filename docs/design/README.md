# Resto — mobile visual system

**Status: approved by Islam, 2026-12-26** (logo, palette and eight-screen direction).
Date: 1 December 2026. These are static mobile mockups; no web app is included.

![Eight mobile screens](overview.png)

## Deliverables

| PNG | Screen |
| --- | --- |
| 01-sign-in.png | Phone login and guest alternative |
| 02-restaurants.png | Discovery, search, per-person budget and discount filter |
| 03-restaurant.png | Restaurant details, reviews and directions |
| 04-menu.png | Table context, categories, item discount and quantity |
| 05-cart.png | Quantity, note, coupon and server totals |
| 06-payment.png | Android payment concept (not a native wallet sheet) |
| 07-order-status.png | Paid -> accepted -> preparing -> ready -> served |
| 08-profile.png | Identity, loyalty progress, language and logout |
| logo-proposal.png | Original fork/R monogram, 1024x1024 |
| palette.png | Palette with hex values |
| overview.png | All eight screens on one review board |

Individual screens are 780x1688 (390x844 logical size at 2x). All values and
restaurant data are illustrative contract examples, NOT real listings or payment
confirmations. No external photos, logo assets or unlicensed fonts are bundled.
The food illustration is original geometric placeholder artwork. Real photos
must be obtained with restaurant permission later.

## Visual system

- Primary Forest #125C45; Cream #F7F8F2; Mint #E4EEE6; Ink #18241F.
- Accent #F3B46B is decorative; do not use as small text on white.
- System sans-serif (Segoe UI in these mockups, platform default in Flutter).
- 24 logical px horizontal margins; 8 px spacing grid; cards radius 20–24;
  buttons 54 px high. Use localized native/Flutter semantics in implementation.
- Keep contrast, 48 px touch targets, scrolling at large text sizes and layout
  tests for 320 px devices. Static mockups do not themselves prove accessibility.

## Flow and implementation boundaries

Browse without login. Table QR establishes restaurant/table context. Login is
required only for a protected action such as ordering. Empty, loading, network,
validation and permission states must be implemented with the respective feature.
No artificial delivery estimate is shown because the contract supplies none.

The cart example uses two items at 1530 qepik each: subtotal 3600, discount 540,
no coupon, total 3060. The UI must display the server Order as final truth, not
trust client arithmetic. Loyalty example is 7/10; actual eligibility is server-side.

Payment rendering is conceptual. Real Apple Pay/Google Pay uses provider/OS-approved
buttons and sheets after the provider contract is agreed, not a custom copy of a
native wallet. Do not infer a provider payload or new API from this mockup.

AZ copy is shown for visual review; shipped UI strings must exist in AZ/EN/RU ARB.
## Flutter implementation — P21

The PNGs above remain references. [Screen comparison and exceptions](ALIGNMENT.md)
includes restaurant tablet screens, which have no dedicated mockup.

| Mockup | Implemented counterpart |
| --- | --- |
| 01 | Phone sign-in + separate OTP. Guest browsing is already the default. |
| 02 | Discovery list with search and a filter sheet. |
| 03 | Restaurant details, reviews, map links and menu action. |
| 04 | Menu, horizontal categories, availability and quantities. |
| 05 | Cart estimate + checkout with coupon + server receipt. |
| 06 | Payment screen, sandbox only. Native wallet flow is **not** live. |
| 07 | Order receipt, progress, permitted cancellation and served-order review. |
| 08 | Profile, loyalty, history, language and account actions. |

[Current Android captures](../release/listing.md) are actual customer UI, not mockups.

## Reproduce

From repository root, with installed Segoe UI (Windows) or DejaVu Sans (Linux):

```sh
uv run --with pillow docs/design/render.py
```

## Approval scope

[Q8 closed](../handoff/QUESTIONS.md) on the owner's decision. This approves the
visual direction, not release builds, store submission or payment processing.
