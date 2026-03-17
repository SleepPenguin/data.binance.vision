# 最快的 data.binance.vision 下载工具

用于批量抓取 Binance 公共数据站点 `https://data.binance.vision` 的 ZIP 文件。

当前项目核心只有两个脚本：

- `gen_url.py`：按规则生成 ZIP 下载链接列表（`.url` 文件）。
- `fetch_zip_file.py`：读取链接列表并并发下载文件。

## 1. 环境要求

- Python 3.9+
- 推荐先创建虚拟环境

安装依赖：

```bash
pip install aiohttp aiofiles tqdm
```

## 2. 快速开始

标准流程分两步：

1. 先生成 URL 列表
2. 再下载 URL 列表里的 ZIP

### 步骤 1：生成 URL 列表

示例（USDT 永续，月线 1m K 线）：

```bash
python gen_url.py --pattern "data/futures/um/monthly/klines/SYMBOL/1m/" --symbol-glob "*USDT"
```

执行后会在当前目录生成一个 `.url` 文件，例如：

```text
data_futures_um_monthly_klines_SYMBOL_1m_USDT_2026-03.url
```

### 步骤 2：批量下载 ZIP

```bash
python fetch_zip_file.py --url-file data_futures_um_monthly_klines_SYMBOL_1m_USDT_2026-03.url --max-concurrency 10
```

下载后的文件会保留 Binance 原始目录结构，例如：

```text
data/futures/um/monthly/klines/BTCUSDT/1m/BTCUSDT-1m-2026-03.zip
```

## 3. 参数说明

### 3.1 gen_url.py

- `--pattern`：必填。路径模板，必须包含 `SYMBOL` 占位符。
- `--symbol-glob`：必填。交易对过滤规则，使用 shell 风格通配符（`fnmatch`），如 `*USDT`。

说明：

- 输出文件名会自动根据 `pattern` 和 `symbol-glob` 生成。
- 当 `pattern` 中包含 `monthly`，文件名日期是 `YYYY-MM`。
- 否则日期是 `YYYY-MM-DD`。
- 若同名 `.url` 文件已存在，脚本会直接提示已存在并跳过生成。

### 3.2 fetch_zip_file.py

- `-f, --url-file`：URL 列表文件路径，默认 `test_url.txt`。
- `-c, --max-concurrency`：最大并发下载数，默认 `10`。

说明：

- 脚本会自动重试失败请求（最多 3 次，指数退避）。
- 单个 URL 最终失败后，会记录到 `你的url文件名.failed`。

## 4. 常用 pattern 示例

```bash
python gen_url.py --pattern "data/spot/daily/klines/SYMBOL/1m/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/daily/klines/SYMBOL/1m/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/monthly/fundingRate/SYMBOL/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/daily/metrics/SYMBOL/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/daily/indexPriceKlines/SYMBOL/1m/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/daily/markPriceKlines/SYMBOL/1m/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/daily/premiumIndexKlines/SYMBOL/1m/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/monthly/aggTrades/SYMBOL/" --symbol-glob "*USDT"
python gen_url.py --pattern "data/futures/um/monthly/klines/SYMBOL/1m/" --symbol-glob "*USDT"
```

## 5. 失败重试与断点续传行为

### 5.1 失败日志

- `gen_url.py` 请求失败会记录到：`failed.txt`
- `fetch_zip_file.py` 下载失败会记录到：`<url_file>.failed`

### 5.2 已下载检查

`fetch_zip_file.py` 在下载前会检查：

- 目标 ZIP 文件是否已存在
- 或对应 `.done` 文件是否存在

若存在则跳过该 URL，不重复下载。

## 6. 代理与网络

`gen_url.py` 的 HTTP 会话启用了 `trust_env=True`，可读取环境变量代理。

PowerShell 示例：

```powershell
$Env:https_proxy = "http://127.0.0.1:7890"
python gen_url.py --pattern "data/futures/um/monthly/klines/SYMBOL/1m/" --symbol-glob "*USDT"
```

## 7. 作为 Python 函数调用（可选）

```python
import asyncio
from gen_url import gen_url
from fetch_zip_file import fetch_zip_file

async def main():
 await gen_url("data/futures/um/monthly/klines/SYMBOL/1m/", "*USDT")
 await fetch_zip_file("data_futures_um_monthly_klines_SYMBOL_1m_USDT_2026-03.url", 10)

asyncio.run(main())
```

## 8. 注意事项

- `--pattern` 和 `--symbol-glob` 建议始终显式传入。
- URL 文件通常很大时，先用较低并发（如 5~10）测试，再逐步提高。
- 如果你想重新生成同名 `.url` 文件，先删除旧文件。
