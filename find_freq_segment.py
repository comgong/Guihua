import numpy as np

def find_freq_segment(frequency):
    """Map each frequency to its 60 MHz segment index.

    Parameters
    ----------
    frequency : array-like
        Central frequency values.

    Returns
    -------
    np.ndarray
        Segment indices starting at 1.
    """
    freq = np.asarray(frequency)
    return np.ceil((freq - 220) / 60).astype(int)
