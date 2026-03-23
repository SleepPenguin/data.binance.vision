SELECT * FROM klines_1m FINAL WHERE symbol = 'BNXUSDT' AND datetime <= '2023-02-22 14:45:00' ORDER BY datetime DESC;

SELECT DISTINCT symbol FROM klines_1m;

SELECT timezone();

SELECT version();


SELECT * FROM klines_5m WHERE symbol = 'BNXUSDT' AND datetime <= '2023-02-22 14:45:00' ORDER BY datetime DESC;

SELECT * FROM klines_1d WHERE symbol = 'BTCUSDT' ORDER BY datetime;
