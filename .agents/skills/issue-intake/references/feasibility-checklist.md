# Shopify feasibility checklist (features)
Ask each question that applies. Verify with Shopify Dev MCP or shopify.dev when available; record answers and links under Known Constraints.

- API: is the needed data or action in the Admin GraphQL version the app pins? Is anything used deprecated in the next two versions?
- Plan: does it need Shopify Plus (for example checkout UI extensions on the information, shipping or payment steps)?
- Functions: do current Function limits (input size, instruction count, active discounts or functions per store) allow it?
- Checkout: only Checkout Extensibility surfaces; no checkout.liquid.
- Theme: theme app extensions need an Online Store 2.0 theme, and app embeds must be enabled by the merchant.
- Data: does it read or store protected customer data (needs approved access level) or new personal data (GDPR webhooks)?
- Scopes: does it need a new API scope? Every merchant must then re-approve the app, so the task is high risk.
- Rate limits: GraphQL cost, bulk operations, webhook volume at the largest merchant's size.
- Markets: multiple currencies, languages, B2B or POS impact.
- Payments (PayPal, Razorpay): supported currencies, regions, refunds and webhook behaviour.
- App Store: does it affect Built for Shopify requirements or the listing?
