# 0007. The maps of the next 48 hours come from AROME
- Date: 2026-12-12
- Status: accepted

## Context
Only the next hour had a map, from AROME-PI
([decision 0004](0004-rain-map-from-arome-pi.md)). The user also wants a map
for the next 24 hours and for the 24 hours after them. AROME-PI stops after
6 hours.

Météo-France has two models on its API portal. We compared them on
2026-12-12, at 20:45:

| | AROME-PI | AROME |
|---|---|---|
| A new run | Each hour | Each 3 hours |
| Last run | 45 minutes before | Almost 5 hours before |
| Images | Each 15 minutes | Each hour |
| Range | 6 hours | 51 hours |

## Decision
- AROME-PI stays the source of the map of Now: its image of each 15 minutes
  shows where a shower goes.
- The map of Now goes from 45 minutes before now to 45 minutes after it: the
  past shows where a shower comes from. The WMS gives the images of the last
  4 days, with the same request. They are forecasts too, made just before
  their time, not the rain that the radar measured. This replaces the "next
  hour" of decision 0004.
- AROME is the source of the maps of +24 h and +48 h.
- These two views show one image each, for the middle of their period: 12
  and 36 hours after the hour of now. A new run comes about 8 hours after
  the start of the one before it, so AROME always has at least 43 hours.
- The less precise the forecast, the larger the map. This replaces the
  "about 30 to 40 km" of decision 0004 for these two views.
- The app has one key for the two models. A key of the portal opens the APIs
  that its user had when they made it.
- The rain of AROME is its layer `REFLECTIVITY_MAX_DBZ`, in its default
  style: its colors are near the ones of AROME-PI.
- The settings also name OpenStreetMap. The larger maps show the countries
  around France, and IGN does not tell where this part of Plan IGN comes from.

## Other options
- AROME for all the maps: one model only, but the map of Now would have 2
  images, not 7, from a run that is 5 to 8 hours old. The showers would not
  move.
- The past from the radar: another API of the portal, with a third
  subscription. We did not try it.
- The end of each period: AROME does not always have 48 hours.
- An image for each hour of the day: up to 24 images, for a forecast that is
  not precise to the hour.
- The layer `TOTAL_PRECIPITATION` of AROME: other colors, and numbers in the
  image.
- France in the middle of the map of +48 h: all of France shows, but the
  place needs a mark.

## Consequences
- A key with AROME-PI only still gives the map of Now. The two other maps
  then tell that the key is refused for AROME.
- The graph can tell rain while the map of the middle of its period is dry.
- A large map is not exact at its top and its bottom: see the feature.
