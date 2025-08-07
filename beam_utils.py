"""Beam and channel mapping utilities translated from MATLAB."""

from typing import List


# Mapping tables from MATLAB implementations
SEG_TO_RX = {
    1: [1, 5, 9, 13],
    2: [2, 6, 10, 14],
    3: [3, 7, 11, 15],
    4: [4, 8, 12, 16],
    5: [17, 21, 25, 29],
    6: [18, 22, 26, 30],
    7: [19, 23, 27, 31],
    8: [20, 24, 28, 32],
    9: [33, 37, 41, 45],
    10: [34, 38, 42, 46],
    11: [35, 39, 43, 47],
    12: [36, 40, 44, 48],
    13: [61],
}

SEG_TO_PTRX = {
    1: [1, 5],
    2: [2, 6],
    3: [3, 7],
    4: [4, 8],
    5: [17, 21],
    6: [18, 22],
    7: [19, 23],
    8: [20, 24],
    9: [33, 37],
    10: [34, 38],
    11: [35, 39],
    12: [36, 40],
    13: [61],
}

BEAM_TO_SEG = {
    1: 1, 27: 1, 53: 1, 34: 1, 15: 1,
    6: 2, 36: 2, 58: 2, 26: 2, 23: 2,
    7: 3, 44: 3, 59: 3, 18: 3, 24: 3,
    2: 4, 28: 4, 60: 4, 25: 4, 16: 4,
    12: 5, 29: 5, 48: 5, 11: 5, 31: 5,
    19: 6, 37: 6, 54: 6, 5: 6, 39: 6,
    20: 7, 45: 7, 55: 7, 10: 7, 47: 7,
    13: 8, 38: 8, 49: 8, 17: 8, 40: 8,
    14: 9, 51: 9, 56: 9, 4: 9, 32: 9,
    21: 10, 57: 10, 50: 10, 3: 10, 41: 10,
    30: 11, 52: 11, 43: 11, 8: 11, 42: 11,
    22: 12, 46: 12, 35: 12, 9: 12, 33: 12,
    61: 13,
}


def beam2seg(beam: int) -> int:
    return BEAM_TO_SEG.get(beam, 0)


def seg2rx_sta(seg: int) -> List[int]:
    return SEG_TO_RX.get(seg, [])


def seg2ptrx_sta(seg: int) -> List[int]:
    return SEG_TO_PTRX.get(seg, [])


def beam2rx(beam: int) -> List[int]:
    seg = beam2seg(beam)
    static_rx = seg2rx_sta(seg)
    flexible_rx = list(range(49, 61))
    return static_rx + flexible_rx


def beam2ptrx(beam: int) -> List[int]:
    seg = beam2seg(beam)
    static_rx = seg2ptrx_sta(seg)
    flexible_rx = list(range(49, 57))
    return static_rx + flexible_rx
