-- The times are in seconds since 1970.
CREATE TABLE IF NOT EXISTS codes (code TEXT PRIMARY KEY, diamonds INTEGER NOT NULL, uses INTEGER NOT NULL, made INTEGER);
CREATE TABLE IF NOT EXISTS redemptions (code TEXT NOT NULL, device TEXT NOT NULL, at INTEGER, PRIMARY KEY (code, device));
