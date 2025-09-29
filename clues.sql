-- Clue #1: Find the least populated country in Southern Europe.
-- (Return code, name and population so we can reference it later.)
SELECT code, name, population
FROM countries
WHERE region = 'Southern Europe'
ORDER BY population ASC
LIMIT 1;


-- Clue #2: Find the officially recognized language(s) in that country.
-- We detect common ways the isofficial flag might be stored.
SELECT cl.language, cl.isofficial
FROM countrylanguages cl
WHERE cl.countrycode = (
  SELECT code
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
)
AND (
  cl.isofficial = 'T'
  OR cl.isofficial = 't'
  OR cl.isofficial = TRUE
  OR cl.isofficial = 'true'
);


-- Clue #3: Find a nearby country (same region) that speaks ONLY that language.
-- (We require that the country has exactly one language row and that that row's language
--  matches the official language we found above.)
SELECT c.code, c.name
FROM countries c
JOIN countrylanguages cl ON cl.countrycode = c.code
WHERE c.region = (
  SELECT region
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
)
AND cl.language = (
  SELECT cl2.language
  FROM countrylanguages cl2
  WHERE cl2.countrycode = (
    SELECT code
    FROM countries
    WHERE region = 'Southern Europe'
    ORDER BY population ASC
    LIMIT 1
  )
  AND (cl2.isofficial = 'T' OR cl2.isofficial = 't' OR cl2.isofficial = TRUE OR cl2.isofficial = 'true')
  LIMIT 1
)
AND c.code <> (
  SELECT code
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
)
GROUP BY c.code, c.name
HAVING COUNT(*) = 1;  -- only that single language listed for the country


-- Clue #4:
-- In that country from Clue #3, there are only two cities she could be flying to.
-- One city has the same name as the country; return the other city(ies).
SELECT city.name
FROM cities city
WHERE city.countrycode = (
  SELECT c.code
  FROM countries c
  JOIN countrylanguages cl ON cl.countrycode = c.code
  WHERE c.region = (
    SELECT region
    FROM countries
    WHERE region = 'Southern Europe'
    ORDER BY population ASC
    LIMIT 1
  )
  AND cl.language = (
    SELECT cl2.language
    FROM countrylanguages cl2
    WHERE cl2.countrycode = (
      SELECT code
      FROM countries
      WHERE region = 'Southern Europe'
      ORDER BY population ASC
      LIMIT 1
    )
    AND (cl2.isofficial = 'T' OR cl2.isofficial = 't' OR cl2.isofficial = TRUE OR cl2.isofficial = 'true')
    LIMIT 1
  )
  GROUP BY c.code
  HAVING COUNT(*) = 1
  LIMIT 1
)
AND city.name <> (
  SELECT name FROM countries WHERE code = (
    SELECT c.code
    FROM countries c
    JOIN countrylanguages cl ON cl.countrycode = c.code
    WHERE c.region = (
      SELECT region
      FROM countries
      WHERE region = 'Southern Europe'
      ORDER BY population ASC
      LIMIT 1
    )
    AND cl.language = (
      SELECT cl2.language
      FROM countrylanguages cl2
      WHERE cl2.countrycode = (
        SELECT code
        FROM countries
        WHERE region = 'Southern Europe'
        ORDER BY population ASC
        LIMIT 1
      )
      AND (cl2.isofficial = 'T' OR cl2.isofficial = 't' OR cl2.isofficial = TRUE OR cl2.isofficial = 'true')
      LIMIT 1
    )
    GROUP BY c.code
    HAVING COUNT(*) = 1
    LIMIT 1
  )
);


-- Clue #5:
-- We have a city name from Clue #4. Find a city in South America whose name starts with
-- the same prefix as that city but does not end the same (i.e. "similar but doesn't end the same").
-- Then show which country that South American city is in.
-- Approach: take the Clue#4 city, drop its last character to create a prefix, find SA cities starting with that prefix but not equal.
WITH target_city AS (
  SELECT city.name AS name, city.countrycode AS ccode
  FROM cities city
  WHERE city.countrycode = (
    SELECT c.code
    FROM countries c
    JOIN countrylanguages cl ON cl.countrycode = c.code
    WHERE c.region = (
      SELECT region
      FROM countries
      WHERE region = 'Southern Europe'
      ORDER BY population ASC
      LIMIT 1
    )
    AND cl.language = (
      SELECT cl2.language
      FROM countrylanguages cl2
      WHERE cl2.countrycode = (
        SELECT code
        FROM countries
        WHERE region = 'Southern Europe'
        ORDER BY population ASC
        LIMIT 1
      )
      AND (cl2.isofficial = 'T' OR cl2.isofficial = 't' OR cl2.isofficial = TRUE OR cl2.isofficial = 'true')
      LIMIT 1
    )
    GROUP BY c.code
    HAVING COUNT(*) = 1
    LIMIT 1
  )
  AND city.name <> (
    SELECT name FROM countries WHERE code = (
      SELECT c.code
      FROM countries c
      JOIN countrylanguages cl ON cl.countrycode = c.code
      WHERE c.region = (
        SELECT region
        FROM countries
        WHERE region = 'Southern Europe'
        ORDER BY population ASC
        LIMIT 1
      )
      AND cl.language = (
        SELECT cl2.language
        FROM countrylanguages cl2
        WHERE cl2.countrycode = (
          SELECT code
          FROM countries
          WHERE region = 'Southern Europe'
          ORDER BY population ASC
          LIMIT 1
        )
        AND (cl2.isofficial = 'T' OR cl2.isofficial = 't' OR cl2.isofficial = TRUE OR cl2.isofficial = 'true')
        LIMIT 1
      )
      GROUP BY c.code
      HAVING COUNT(*) = 1
      LIMIT 1
    )
  )
  LIMIT 1
),
prefix AS (
  SELECT name, -- the prefix is the target name without its last character
         LEFT(name, GREATEST(LENGTH(name) - 1, 1)) AS pref
  FROM target_city
)
SELECT s.name AS south_american_city, ctr.name AS country_name
FROM cities s
JOIN countries ctr ON s.countrycode = ctr.code
JOIN prefix p ON TRUE
WHERE ctr.continent = 'South America'
  AND s.name ILIKE p.pref || '%'    -- starts with the prefix
  AND s.name <> p.name              -- but is not exactly the same name
LIMIT 5;  -- return a few candidates if there are ties


-- Clue #6:
-- Find the capital of the country where that South American city (from Clue #5) is located.
-- (We use the first matching South American city if multiple were returned above.)
WITH sa_city AS (
  -- Pick the first candidate South American city found by Clue #5 logic
  SELECT s.name AS sa_city_name, ctr.code AS sa_country_code
  FROM cities s
  JOIN countries ctr ON s.countrycode = ctr.code
  JOIN (
    SELECT LEFT(name, GREATEST(LENGTH(name) - 1, 1)) AS pref
    FROM (
      SELECT city.name AS name
      FROM cities city
      WHERE city.countrycode = (
        SELECT c.code
        FROM countries c
        JOIN countrylanguages cl ON cl.countrycode = c.code
        WHERE c.region = (
          SELECT region
          FROM countries
          WHERE region = 'Southern Europe'
          ORDER BY population ASC
          LIMIT 1
        )
        AND cl.language = (
          SELECT cl2.language
          FROM countrylanguages cl2
          WHERE cl2.countrycode = (
            SELECT code
            FROM countries
            WHERE region = 'Southern Europe'
            ORDER BY population ASC
            LIMIT 1
          )
          AND (cl2.isofficial = 'T' OR cl2.isofficial = 't' OR cl2.isofficial = TRUE OR cl2.isofficial = 'true')
          LIMIT 1
        )
        GROUP BY c.code
        HAVING COUNT(*) = 1
        LIMIT 1
      )
      AND city.name <> (
        SELECT name FROM countries WHERE code = (
          SELECT c.code
          FROM countries c
          JOIN countrylanguages cl ON cl.countrycode = c.code
          WHERE c.region = (
            SELECT region
            FROM countries
            WHERE region = 'Southern Europe'
            ORDER BY population ASC
            LIMIT 1
          )
          AND cl.language = (
            SELECT cl2.language
            FROM countrylanguages cl2
            WHERE cl2.countrycode = (
              SELECT code
              FROM countries
              WHERE region = 'Southern Europe'
              ORDER BY population ASC
              LIMIT 1
            )
            AND (cl2.isofficial = 'T' OR cl2.isofficial = 't' OR cl2.isofficial = TRUE OR cl2.isofficial = 'true')
            LIMIT 1
          )
          GROUP BY c.code
          HAVING COUNT(*) = 1
          LIMIT 1
        )
      )
      LIMIT 1
    ) t
  ) pref ON TRUE
  WHERE ctr.continent = 'South America'
    AND s.name ILIKE pref.pref || '%'
    AND s.name <> pref.pref
  LIMIT 1
)
SELECT cap.name AS capital_city_name, c.name AS country_name
FROM sa_city
JOIN countries c ON c.code = sa_city.sa_country_code
JOIN cities cap ON cap.id = c.capital;


-- Clue #7:
-- The riddle references a city "of ninety-one thousand and now, eighty five".
-- Interpret that as a population of 91,085 and search for a matching city.
SELECT name, countrycode, population
FROM cities
WHERE population = 91085;

-- If no exact 91,085 exists in your dataset, try a close match (e.g. within a small range):
SELECT name, countrycode, population
FROM cities
WHERE population BETWEEN 91000 AND 91099
ORDER BY ABS(population - 91085)
LIMIT 5;
