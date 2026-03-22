CREATE DATABASE binance_futures_um;
USE binance_futures_um;

CREATE TABLE klines_1m
(
    symbol                 LowCardinality(String),
    datetime               Datetime('UTC'),
    open                   Float64,
    high                   Float64,
    low                    Float64,
    close                  Float64,
    volume                 Float64,
    quote_volume           Float64,
    num_trades             Int64,
    taker_buy_volume       Float64,
    taker_buy_quote_volume Float64,
    source                 String,
    insert_at              Datetime DEFAULT now()
) ENGINE = ReplacingMergeTree(insert_at)
      ORDER BY (symbol, datetime)
      PARTITION BY symbol;

-- 初始化数据
INSERT INTO klines_1m
(symbol,
 datetime,
 open,
 high,
 low,
 close,
 volume,
 quote_volume,
 num_trades,
 taker_buy_volume,
 taker_buy_quote_volume,
 source)
SELECT splitByChar('-', _file)[1] AS symbol,
       toDateTime(open_time / 1000, 'UTC'),
       open,
       high,
       low,
       close,
       volume,
       quote_volume,
       `count`                    AS num_trades,
       taker_buy_volume,
       taker_buy_quote_volume,
       _file                      AS source
FROM file(
        'data.binance.vision/data/futures/um/monthly/klines/*USDT/1m/*.zip :: *.csv',
        'CSV',
        'open_time Int64,
         open Float64,
         high Float64,
         low Float64,
         close Float64,
         volume Float64,
         close_time Int64,
         quote_volume Float64,
         count Int64,
         taker_buy_volume Float64,
         taker_buy_quote_volume Float64,
         ignore Int64'
     );


CREATE TABLE klines_1m_holes
(
    symbol      LowCardinality(String),
    hole_start  Datetime('UTC'),
    hole_end    Datetime('UTC'),
    price       Float64,
    gap_minutes Int64,
    insert_at   Datetime DEFAULT now()
) ENGINE = MergeTree()
      ORDER BY symbol;


CREATE MATERIALIZED VIEW v_klines_1m_holes
    REFRESH EVERY 1 DAY TO klines_1m_holes AS
WITH main AS (SELECT symbol,
                     datetime                                                                     AS hole_start,
                     lag(datetime, 1, datetime) OVER (PARTITION BY symbol ORDER BY datetime DESC) AS hole_end,
                     close                                                                        AS price
              FROM klines_1m FINAL)
SELECT symbol,
       hole_start,
       hole_end,
       price,
       dateDiff('minute', hole_start, hole_end) - 1 AS gap_minutes
FROM main
WHERE gap_minutes > 0;


-- 创建其余周期的表
CREATE TABLE klines_5m
(
    symbol                 LowCardinality(String),
    datetime               Datetime('UTC'),
    open                   Float64,
    high                   Float64,
    low                    Float64,
    close                  Float64,
    volume                 Float64,
    quote_volume           Float64,
    num_trades             Int64,
    taker_buy_volume       Float64,
    taker_buy_quote_volume Float64
) ENGINE = MergeTree()
      ORDER BY (symbol, datetime)
      PARTITION BY toYYYYMM(datetime);


CREATE MATERIALIZED VIEW mv_klines_5m
REFRESH EVERY 1 DAY DEPENDS ON v_klines_1m_holes TO klines_5m AS
SELECT symbol,
       toStartOfInterval(datetime, INTERVAL 5 MINUTE) AS datetime,
       argMin(open, datetime)                         AS open,
       max(high)                                      AS high,
       min(low)                                       AS low,
       argMax(close, datetime)                        AS close,
       sum(volume)                                    AS volume,
       sum(quote_volume)                              AS quote_volume,
       sum(num_trades)                                AS num_trades,
       sum(taker_buy_volume)                          AS taker_buy_volume,
       sum(taker_buy_quote_volume)                    AS taker_buy_quote_volume
FROM klines_1m FINAL
GROUP BY symbol, datetime;


CREATE TABLE klines_15m
(
    symbol                 LowCardinality(String),
    datetime               Datetime('UTC'),
    open                   Float64,
    high                   Float64,
    low                    Float64,
    close                  Float64,
    volume                 Float64,
    quote_volume           Float64,
    num_trades             Int64,
    taker_buy_volume       Float64,
    taker_buy_quote_volume Float64
) ENGINE = MergeTree()
      ORDER BY (symbol, datetime)
      PARTITION BY toYYYYMM(datetime);


CREATE MATERIALIZED VIEW mv_klines_15m
REFRESH EVERY 1 DAY DEPENDS ON mv_klines_5m TO klines_15m AS
SELECT symbol,
       toStartOfInterval(datetime, INTERVAL 15 MINUTE) AS datetime,
       argMin(open, datetime)                         AS open,
       max(high)                                      AS high,
       min(low)                                       AS low,
       argMax(close, datetime)                        AS close,
       sum(volume)                                    AS volume,
       sum(quote_volume)                              AS quote_volume,
       sum(num_trades)                                AS num_trades,
       sum(taker_buy_volume)                          AS taker_buy_volume,
       sum(taker_buy_quote_volume)                    AS taker_buy_quote_volume
FROM klines_5m
GROUP BY symbol, datetime;


CREATE TABLE klines_30m
(
    symbol                 LowCardinality(String),
    datetime               Datetime('UTC'),
    open                   Float64,
    high                   Float64,
    low                    Float64,
    close                  Float64,
    volume                 Float64,
    quote_volume           Float64,
    num_trades             Int64,
    taker_buy_volume       Float64,
    taker_buy_quote_volume Float64
) ENGINE = MergeTree()
      ORDER BY (symbol, datetime)
      PARTITION BY toYYYYMM(datetime);


CREATE MATERIALIZED VIEW mv_klines_30m
REFRESH EVERY 1 DAY DEPENDS ON mv_klines_15m TO klines_30m AS
SELECT symbol,
       toStartOfInterval(datetime, INTERVAL 30 MINUTE) AS datetime,
       argMin(open, datetime)                         AS open,
       max(high)                                      AS high,
       min(low)                                       AS low,
       argMax(close, datetime)                        AS close,
       sum(volume)                                    AS volume,
       sum(quote_volume)                              AS quote_volume,
       sum(num_trades)                                AS num_trades,
       sum(taker_buy_volume)                          AS taker_buy_volume,
       sum(taker_buy_quote_volume)                    AS taker_buy_quote_volume
FROM klines_15m
GROUP BY symbol, datetime;


CREATE TABLE klines_1h
(
    symbol                 LowCardinality(String),
    datetime               Datetime('UTC'),
    open                   Float64,
    high                   Float64,
    low                    Float64,
    close                  Float64,
    volume                 Float64,
    quote_volume           Float64,
    num_trades             Int64,
    taker_buy_volume       Float64,
    taker_buy_quote_volume Float64
) ENGINE = MergeTree()
      ORDER BY (symbol, datetime)
      PARTITION BY toYear(datetime);


CREATE MATERIALIZED VIEW mv_klines_1h
REFRESH EVERY 1 DAY DEPENDS ON mv_klines_30m TO klines_1h AS
SELECT symbol,
       toStartOfInterval(datetime, INTERVAL 1 HOUR) AS datetime,
       argMin(open, datetime)                         AS open,
       max(high)                                      AS high,
       min(low)                                       AS low,
       argMax(close, datetime)                        AS close,
       sum(volume)                                    AS volume,
       sum(quote_volume)                              AS quote_volume,
       sum(num_trades)                                AS num_trades,
       sum(taker_buy_volume)                          AS taker_buy_volume,
       sum(taker_buy_quote_volume)                    AS taker_buy_quote_volume
FROM klines_30m
GROUP BY symbol, datetime;

CREATE TABLE klines_1d
(
    symbol                 LowCardinality(String),
    datetime               Datetime('UTC'),
    open                   Float64,
    high                   Float64,
    low                    Float64,
    close                  Float64,
    volume                 Float64,
    quote_volume           Float64,
    num_trades             Int64,
    taker_buy_volume       Float64,
    taker_buy_quote_volume Float64
) ENGINE = MergeTree()
      ORDER BY (symbol, datetime)
      PARTITION BY toYear(datetime);


CREATE MATERIALIZED VIEW mv_klines_1d
REFRESH EVERY 1 DAY DEPENDS ON mv_klines_1h TO klines_1d AS
SELECT symbol,
       toStartOfInterval(datetime, INTERVAL 1 DAY) AS datetime,
       argMin(open, datetime)                         AS open,
       max(high)                                      AS high,
       min(low)                                       AS low,
       argMax(close, datetime)                        AS close,
       sum(volume)                                    AS volume,
       sum(quote_volume)                              AS quote_volume,
       sum(num_trades)                                AS num_trades,
       sum(taker_buy_volume)                          AS taker_buy_volume,
       sum(taker_buy_quote_volume)                    AS taker_buy_quote_volume
FROM klines_1h
GROUP BY symbol, datetime;
