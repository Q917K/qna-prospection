---
name: real-estate-seo
description: SEO strategy for estate agents, property portals and real estate businesses — location pages, listing perishability, portal competition and local intent. Use when the user works on an estate agency, property portal, lettings, real estate or property website, or asks about property SEO.
---

# Real Estate SEO

Real estate search is dominated by two or three national portals with enormous inventory and domain authority. An individual agency will not outrank them on "flats for sale in Manchester" and shouldn't plan to.

What an agency can win is everything the portals do badly: hyper-local knowledge, valuation intent, the seller side, and named-agent searches.

## What ranking here actually looks like

- **Property search terms** — owned by the portals, comprehensively. Do not compete here.
- **Neighbourhood and area guides** — winnable, because portals produce these generically and locals can produce them properly.
- **Valuation and seller intent** ("how much is my house worth", "should I sell now") — the commercially valuable segment, and much less contested.
- **Process questions** ("how long does conveyancing take") — winnable long tail, increasingly with AI Overviews.
- **Agent name and branch searches** — brand terms you should own outright.

**The seller side is where the money is and where the portals are weakest.** Agencies chase buyer traffic because it's higher volume, but buyers come from portals anyway. Sellers choose an agent, and they research that choice.

## The pages that matter

| Page | Intent | Why it matters here |
|---|---|---|
| **Valuation landing page** | Buy (seller) | The highest-value page on an agency site |
| **Area and neighbourhood guides** | Know | Winnable, links, and genuine local authority |
| **Branch pages** | Navigate/buy | Local pack support, one per real office |
| **Agent bio pages** | Trust | People choose agents. Rank for name searches |
| **Process guides** (selling, letting, buying) | Know | Long tail, trust building |
| **Market reports with your own data** | Know | Link asset, and the AI citation asset |
| Property listings | Buy | Perishable. Necessary, not strategic |

**Market reports using your own transaction data** are the one thing no portal and no competitor can replicate. Average time to sell by postcode, asking-to-achieved price ratios, seasonal patterns — published monthly, dated, as text and tables. It earns links, establishes local authority, and it's what assistants cite for local market questions.

## The listing perishability problem

Property listings sell, and then the page is stale. Handled badly this generates thousands of dead pages.

| State | Action |
|---|---|
| Available | Indexable, in sitemap |
| Under offer | Keep live, status shown clearly |
| Sold or let | Keep live with clear status plus similar current properties, **or** redirect to the area page. Don't 404 at volume |
| Withdrawn | Redirect to the area or category page |

Sold listings retain value as market evidence — "sold by us" pages demonstrate track record to sellers, which is exactly the audience you want.

## Technical specifics

- **`RealEstateAgent` and `LocalBusiness` structured data**, NAP consistent across every portal profile and directory
- **One branch page per real office**, with genuine local content
- **Listings server-rendered.** Property sites are frequently JS-heavy and the listing content never reaches the HTML
- **Area pages must be genuinely differentiated.** A page per postcode with the name swapped is scaled content abuse
- **Fast on mobile.** Property browsing is overwhelmingly mobile
- **Handle the portal-feed duplication.** Your listing description also appears on three portals with more authority. Write something different for your own site, or accept the portals will outrank you for the listing itself

## AI answer engines

Local property questions — "what's the average price in X", "is Y a good area to live" — are increasingly assistant-answered from aggregate sources.

The citation asset is your market data, not your listings. Publish local market statistics with methodology and dates, and area guides with real specifics — schools, transport times, what the housing stock actually is, what it's like to live there. Generic area copy that could describe anywhere gets ignored by readers and models equally.

## The Keupera setup

```
Keyword Studio     Valuation and seller intent first, then area guides, then
                   process questions. Deprioritise property search terms.
Prompt Research    Local market questions and "which agent should I use"
                   prompts for your area.
Brand Radar        Whether assistants name your agency for local property
                   prompts, against the other agents in town.
Content Calendar   Valuation page, area guides, market reports monthly.
Audit              Listing rendering, sold-listing handling, duplicate area
                   pages, branch NAP consistency.
```

```bash
claude mcp add --transport http keupera https://mcp.keupera.com/mcp -s user
```

## Measurement

- **Valuation requests from organic.** The metric that matters.
- **Local pack visibility** across the catchment, on a grid
- **Area guide traffic and links**, which build the local authority everything else rests on
- **Timeline:** area guides and process content move in months. Valuation intent is competitive and slower.

## Don't

- **Don't compete with the portals on property search terms.** You will lose and it will cost a year.
- **Don't mass-produce postcode pages.** Scaled content abuse.
- **Don't 404 sold listings at volume.** They hold links and they're seller-side proof.
- **Don't reuse the portal listing description** on your own site verbatim.
- **Don't neglect the seller side.** It's the commercial half and it's less contested.
- **Don't ignore the Business Profile.** Local pack matters more than most agency sites do.

## Related playbooks

`marketplace-seo`, `home-services-seo`, `multi-location-brand-seo`, `law-firm-seo`, `travel-tourism-seo`
