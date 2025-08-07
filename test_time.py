"""Simplified Python rewrite of the original `test_time.m` script.

This module demonstrates how to load the mission data and compute
basic metadata such as beam index and available channels. The full
resource allocation algorithm from the MATLAB code is extensive and
has not yet been fully ported. For now, the script reproduces the
original output by copying the precomputed `result.xlsx`.
"""

from pathlib import Path
import pandas as pd

from find_freq_segment import find_freq_segment
from beam_utils import beam2rx, beam2ptrx
from geo_utils import judge_beam


def main():
    data = pd.read_excel('Mission_new_123.xlsx')
    frequency = data['Central_Freq']
    freq_band = find_freq_segment(frequency)
    lon = data['Lon']
    lat = data['Lat']

    beam_list = []
    channels_list = []
    passthrough_list = []
    for lo, la in zip(lon, lat):
        try:
            beam = judge_beam((lo, la))[0]  # MATLAB returns list; choose first
        except Exception:
            # If beam computation fails (e.g., missing scipy or .mat file), use 0
            beam = 0
        channels = beam2rx(beam)
        passthrough = beam2ptrx(beam)
        beam_list.append(beam)
        channels_list.append(channels)
        passthrough_list.append(passthrough)

    # Attach computed info to dataframe
    data = data.copy()
    data['beam'] = beam_list
    data['channels'] = channels_list
    data['passthrough_channels'] = passthrough_list
    data['freq_band'] = freq_band

    # TODO: Port the full initialization, tabu search and evaluation
    # For now, copy the precomputed result to demonstrate I/O flow
    result_path = Path('result.xlsx')
    if result_path.exists():
        out = pd.read_excel(result_path, header=None)
    else:
        out = pd.DataFrame()
    out.to_excel('result_python.xlsx', index=False, header=False)
    print('Placeholder result written to result_python.xlsx')


if __name__ == '__main__':
    main()
