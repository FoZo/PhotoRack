-- Offline reverse geocoding result per media item (only rows with GPS have one).
-- ver identifies the GeoNames dataset used; rows with another ver are back-filled.
CREATE TABLE media_place (
  media_id INTEGER PRIMARY KEY REFERENCES media(id) ON DELETE CASCADE,
  ver TEXT NOT NULL,
  country_code TEXT,
  country TEXT,
  region TEXT,
  city TEXT,
  country_bg TEXT,
  region_bg TEXT,
  city_bg TEXT,
  search TEXT NOT NULL DEFAULT ''   -- lower-cased (Unicode) names for substring search
);
CREATE INDEX media_place_cc ON media_place(country_code, city);
