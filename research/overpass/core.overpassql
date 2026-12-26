// Named places and building footprints within 800 m of the Veeraraghava temple
// (13.1433 N, 79.9067 E, per Wikipedia). Draft area until the MVP boundary is confirmed.
// Run at https://overpass-turbo.eu or POST to https://overpass-api.de/api/interpreter.
// Save results under reference_only/. Data is ODbL: credit OpenStreetMap contributors.
[out:json][timeout:60];
(
  nwr(around:800,13.1433,79.9067)["name"];
  way(around:800,13.1433,79.9067)["building"];
  way(around:800,13.1433,79.9067)["highway"];
  way(around:800,13.1433,79.9067)["natural"="water"];
  way(around:800,13.1433,79.9067)["landuse"~"reservoir|basin"];
);
out body geom;
