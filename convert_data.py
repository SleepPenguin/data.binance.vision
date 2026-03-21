"""
将原先的data.binance.vision数据转换为parquet格式
"""

import time
from pathlib import Path
import pandas as pd
import os
from concurrent.futures import ThreadPoolExecutor
from itertools import repeat
from typing import Dict


# noinspection PyArgumentList
def read_one_zip(filepath: Path, schema: Dict[str, type]) -> pd.DataFrame:
    print(f'process {filepath}')
    # The data is in a messy format, some are without header, some are with header.
    try:
        # 先尝试无表头读取
        df = pd.read_csv(
            filepath,
            compression="zip",
            header=None,
            names=list(schema.keys()),
            dtype=schema,
        )
    except:        
        df = pd.read_csv(
            filepath,
            compression="zip",
            header=0,
            names=list(schema.keys()),
            dtype=schema,
        )
    df["source"] = filepath.name
    df["symbol"] = df["source"].str.partition("-")[0]
    return df


def convert_zip_data(data_root, pattern, schema, out_pqt):
    if os.path.exists(out_pqt):
        print(f"{out_pqt} already exists, skip converting.")
        return
    start = time.time()
    files = Path(data_root).glob(pattern)
    df_list: list[pd.DataFrame] = []
    with ThreadPoolExecutor() as executor:
        for df in executor.map(read_one_zip, files, repeat(schema)):
            df_list.append(df)
    # for file in files:  # debug
        # df = read_one_zip(file, schema)
        # df_list.append(df)
    df = pd.concat(df_list, ignore_index=True)
    print(df)
    print(df.info(show_counts=True))
    df.to_parquet(out_pqt)
    end = time.time()
    print(f"convert {out_pqt} done, time cost: {end - start:.2f} seconds.")


KLINES_SCHEMA = {
    "open_time": int,
    "open": float,
    "high": float,
    "low": float,
    "close": float,
    "volume": float,
    "close_time": int,
    "quote_volume": float,
    "num_trades": int,
    "taker_buy_volume": float,
    "taker_buy_quote_volume": float,
    "ignore": int,
}

FUNDING_RATE_SCHEMA = {
    "calc_time": int,
    "funding_interval_hours": int,
    "last_funding_rate": float,
}


def main():
    data_root = "."
    convert_zip_data(
        data_root,
        "data/futures/um/monthly/klines/*USDT/1h/*.zip",
        KLINES_SCHEMA,
        "futures_um_USDT_klines_1h.pqt",
    )
    convert_zip_data(
        data_root,
        "data/futures/um/monthly/fundingRate/*USDT/*.zip",
        FUNDING_RATE_SCHEMA,
        "futures_um_USDT_funding_rates.pqt",
    )


if __name__ == "__main__":
    main()
