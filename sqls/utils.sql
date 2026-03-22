-- 查看空间占用
SELECT database,
       table,
       formatReadableSize(sum(bytes)) AS size,
       sum(rows)                      AS rows
FROM system.parts
WHERE active
GROUP BY database, table
ORDER BY sum(bytes) DESC;


-- 查看刷新计划
SELECT * FROM system.view_refreshes;

SELECT database, view, status, read_rows, written_rows FROM system.view_refreshes order by view;

-- 手动刷新
SYSTEM REFRESH VIEW v_klines_1m_holes;