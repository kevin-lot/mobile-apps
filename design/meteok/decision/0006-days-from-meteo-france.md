# 0006. The rain of today and tomorrow comes from Météo-France
- Date: 2026-12-12
- Status: replaced by [0008](0008-rain-from-rainbow.md)

## Context
The app showed only the next hour. The user also wants the rain of today
and of tomorrow. The radar forecast ends after one hour: a day needs the
forecast of a model. The roadmap planned Open-Meteo for it.

## Decision
Meteok uses the hourly forecast of the API of the Météo-France app, the one
of [decision 0001](0001-rain-from-the-meteo-france-app.md).

- One request gives the rain and the temperature of each hour for about
  40 hours, then of each 3 hours.
- The time of an item is the end of its hour. We compared the two readings
  with the total that the API gives for the day: for Bordeaux and Bayonne,
  only this one gives the same sum.
- The app reads only the sums of 1 and 3 hours. Outside France, the API
  gives sums of 6 hours, each 3 hours: they cover the same hours twice.

## Other options
- Open-Meteo: an official API with no key. But it is a second source, and
  the user wants the data of Météo-France only.
- AROME-PI, as for the map: it gives images, and only the next hours.

## Consequences
- The app has one source and one client for all its forecasts of a place.
- This API has no documentation. When it changes, the three views show an
  error.
- The radar and the model can disagree: "Now" can show rain in an hour that
  is dry in "Today".
