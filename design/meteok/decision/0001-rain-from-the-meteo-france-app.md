# 0001. The rain of the next hour comes from the API of the Météo-France app
- Date: 2026-12-11
- Status: replaced by [0008](0008-rain-from-rainbow.md)

## Context
Meteok must tell when a short shower starts or stops, to the minute. A
model forecast (for example AROME on Open-Meteo) does not put a short
shower at the correct time. A forecast from the radar does.

In France, the best radar data comes from Météo-France. It gives the rain
of the next hour in two forms:

- PIAF on the official API portal: a map for each step, to cut and decode
  (GRIB2 or GeoTIFF), with an account on the portal.
- The API of the Météo-France app: the forecast for a point, in JSON. It is
  private and has no documentation.

## Decision
Meteok uses the API of the Météo-France app.

### Access
- One request gives the forecast for the position of the phone.
- The API needs a token. The token is given to the build, out of the
  repository.
- The app makes few requests: one each 5 minutes while the screen is open.

### Code
- One file (`meteo_france_client.dart`) knows the address, the token and
  the format. It gives the model of the app: steps with a time and a level.
- The screen uses only this model. No interface hides the source: another
  source means a new client, and the model stays.

## Other options
- PIAF: official, but each step is a map to cut and decode. This is much
  more code for the same data.
- Open-Meteo (AROME, steps of 15 minutes): free and without a key, but a
  model. It misses the time of short showers.
- Nimbo: a point from the radar, but a grid of 2 km and an update each 10
  minutes. Too coarse for short showers.
- Rainbow: steps of 1 minute, but its update rate in France is not known.

## Consequences
- Météo-France can change or stop this API without a notice. Then the app
  shows an error, and we change the client: Nimbo and Rainbow are the next
  options.
- The token is never in the repository, in a log or in an error.
- The forecast covers France and the places near it. Outside, the API
  answers HTTP 400, and the app tells that it has no forecast here.
- At some places in France, the API flags its product as not available,
  but it still gives radar data. The app shows it, with a note.
