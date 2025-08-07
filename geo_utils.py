"""Geodetic utility functions used for beam selection."""
import math
from typing import Iterable
import numpy as np

EARTH_RADIUS = 6378.137  # km


def lla2ecef(lla: Iterable[float]) -> np.ndarray:
    """Convert latitude, longitude (degrees) and altitude (km) to ECEF coordinates."""
    lat, lon, alt = lla
    lat = math.radians(lat)
    lon = math.radians(lon)
    a = EARTH_RADIUS
    e2 = 0.00669437999014
    N = a / math.sqrt(1 - e2 * (math.sin(lat) ** 2))
    x = (N + alt) * math.cos(lat) * math.cos(lon)
    y = (N + alt) * math.cos(lat) * math.sin(lon)
    z = (N * (1 - e2) + alt) * math.sin(lat)
    return np.array([x, y, z])


def analysis_visiblity(sat: np.ndarray, vector: np.ndarray, angle: float, target: np.ndarray) -> int:
    sat = np.asarray(sat)
    vector = np.asarray(vector)
    target = np.asarray(target)
    v1 = target - sat
    angle_temp = math.degrees(math.acos(np.dot(vector, v1) / (np.linalg.norm(vector) * np.linalg.norm(v1))))
    angle_limit = math.degrees(math.asin(EARTH_RADIUS / np.linalg.norm(sat)))
    temp1 = int(angle_temp < angle_limit and angle_temp <= angle)
    L = np.linalg.norm(v1)
    LLL = np.linalg.norm(sat) * math.sin(math.radians(180 - 90 - angle_limit))
    temp2 = int(L < LLL)
    return int(temp1 and temp2)


def judge_beam(pos):
    """Determine beam index for a given lat/lon position.

    If the supporting ``scipy`` package or the ``61.mat`` file is not
    available, the function returns ``[0]`` so that callers can proceed
    with a placeholder beam index.
    """
    try:
        from scipy.io import loadmat
        data = loadmat('61.mat')
    except Exception:
        return [0]

    sensor_center_lla = data['sensor_center_lla']
    sat_pos = data['sat_pos'].reshape(3)
    antenna = data['antenna'].reshape(3)

    xt = lla2ecef([pos[0], pos[1], 0]) / 1000
    visiblity = []
    for sensor_num in range(sensor_center_lla.shape[0]):
        target_pointing_pos_lla = sensor_center_lla[sensor_num]
        target_pointing_pos = lla2ecef([target_pointing_pos_lla[0], target_pointing_pos_lla[1], target_pointing_pos_lla[2]]) / 1000
        target_pointing_pos_vis = analysis_visiblity(sat_pos, antenna, 8.7, target_pointing_pos)
        temp_vis_minor = analysis_visiblity(sat_pos, antenna, 8.7, xt)
        temp_vec1 = target_pointing_pos - sat_pos
        temp_vec2 = xt - sat_pos
        angle_temp = math.degrees(math.acos(np.dot(temp_vec1, temp_vec2) / (np.linalg.norm(temp_vec1) * np.linalg.norm(temp_vec2))))
        if abs(angle_temp) <= 1.1:
            temp_vis = 1
        else:
            temp_vis = 0
        visiblity.append(int(temp_vis and temp_vis_minor and target_pointing_pos_vis))
    beam = [i+1 for i, v in enumerate(visiblity) if v == 1]
    return beam
