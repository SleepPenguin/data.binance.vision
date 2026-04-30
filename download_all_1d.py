import asyncio
from gen_url import gen_url, build_url_file_name
from fetch_zip_file import fetch_zip_file


async def main():
    patterns = [
        "data/spot/monthly/klines/SYMBOL/1d/",
        "data/spot/daily/klines/SYMBOL/1d/",
        "data/futures/um/monthly/klines/SYMBOL/1d/",
        "data/futures/um/daily/klines/SYMBOL/1d/",
        "data/futures/cm/monthly/klines/SYMBOL/1d/",
        "data/futures/cm/daily/klines/SYMBOL/1d/",
    ]
    symbol_glob = "*"
    for pattern in patterns:
        await gen_url(pattern, symbol_glob)
        url_file_name = build_url_file_name(pattern, symbol_glob)
        await fetch_zip_file(url_file_name, 10)


if __name__ == "__main__":
    asyncio.run(main())
