"""Light attenuation (Lab 5): Python versions of LightFiltrFunc, Estimate_Kd,
Estimate_Kd_without_plots, KdVz and plot_uw_light_profile.

Each function has the same name and inputs as the MATLAB function in the
Support folder.

Underwater Colorimetry Course @ IUI Eilat
"""
import sys
import warnings

import numpy as np
import matplotlib.pyplot as plt


__all__ = [
    "COPS_wl",
    "LightFiltrFunc",
    "Estimate_Kd",
    "Estimate_Kd_without_plots",
    "KdVz",
    "plot_uw_light_profile",
]

# The 19 wavelengths of the radiometers (nm)
COPS_wl = np.array([313, 330, 340, 380, 395, 412, 443, 465, 490, 510, 532, 555,
                    565, 589, 625, 665, 683, 710, 765], dtype=float)


def LightFiltrFunc(unfiltered_dataset, start_depth_for_eval, stop_depth_for_eval, deg_filter):
    """Filters a light cast by the tilt of the sensors and gives the light profile.

    Keeps only the samples in which both sensors (at the surface, Ed0, and at
    depth, Edz) had a roll and a pitch smaller than deg_filter, between the two
    depths. For each kept sample it gives ln(Ed0/Edz) at the 19 wavelengths.

    Inputs:
        unfiltered_dataset     the data field of a light cast (from importdata)
        start_depth_for_eval   first depth to use (meters, a whole number)
        stop_depth_for_eval    last depth to use (meters, a whole number)
        deg_filter             largest roll and pitch allowed (degrees)

    Outputs:
        filtered_depth   depth of each kept sample (N values)
        Light_profile    ln(Ed0/Edz), N x 19

    Based on the MATLAB function by Amir Hadad, 12.01.2026
    """
    data = np.asarray(unfiltered_dataset, dtype=float)
    depth     = data[:, 1]
    Ed0_roll  = data[:, 2]
    Ed0_pitch = data[:, 3]
    Edz_roll  = data[:, 4]
    Edz_pitch = data[:, 5]

    whole = np.round(depth)
    start = np.flatnonzero(whole == start_depth_for_eval)
    stop  = np.flatnonzero(whole == stop_depth_for_eval)

    # Both depths have to exist in the cast, the first above the last
    if start.size == 0 or stop.size == 0 or start[0] >= stop[0]:
        raise ValueError(
            "The depth range %g to %g m cannot be used. Both depths must be whole numbers "
            "within the depth range of the cast, the first smaller than the last."
            % (start_depth_for_eval, stop_depth_for_eval))
    rows = np.arange(start[0], stop[0] + 1)

    level = ((np.abs(Ed0_roll[rows]) < deg_filter) & (np.abs(Ed0_pitch[rows]) < deg_filter)
             & (np.abs(Edz_roll[rows]) < deg_filter) & (np.abs(Edz_pitch[rows]) < deg_filter))
    rows = rows[level]

    # No sample passes the tilt filter
    if rows.size == 0:
        raise ValueError(
            "No sample between %g and %g m has a roll and pitch smaller than %g degrees "
            "in both sensors. Use a larger tilt limit."
            % (start_depth_for_eval, stop_depth_for_eval, deg_filter))

    filtered_depth = depth[rows]
    filtered_Ed0 = data[rows, 6:25]      # MATLAB columns 7:25
    filtered_Edz = data[rows, 25:44]     # MATLAB columns 26:44

    # Negative readings (sensor noise) have no real logarithm. As in the MATLAB
    # plots and fits, the real part ln|Ed0/Edz| is used.
    with np.errstate(divide="ignore", invalid="ignore"):
        Light_profile = np.log(np.abs(filtered_Ed0 / filtered_Edz))
    return filtered_depth, Light_profile


def _report_bad_fits(n_bad):
    """Prints a single warning for all the poorly conditioned fits of a call."""
    if n_bad > 0:
        print("Warning: Polyfit may be poorly conditioned (in %d fits). Reduce the degree of the polynomial."
              % n_bad, file=sys.stderr)


def _show_figures_in_full():
    """Colab: disables the scroll box of the cell output, so that all the
    figures of a cell are shown in full."""
    if "google.colab" in sys.modules:
        try:
            from google.colab import output
            output.no_vertical_scroll()
        except Exception:
            pass


def _fit_Kd(filtered_light_profile, filtered_depth, Evaluation_depth, poly_deg):
    """Kd at the 19 sensor wavelengths, the fitted curves, the depths and the
    number of poorly conditioned fits."""
    z = np.asarray(filtered_depth, dtype=float).ravel()
    profile = np.asarray(filtered_light_profile, dtype=float)
    found = np.flatnonzero(np.round(z) == Evaluation_depth)
    if found.size == 0:
        raise ValueError(
            "Kd cannot be estimated at %g m: the light profile has no sample at this depth. "
            "Choose a whole number within the depth range of the profile." % Evaluation_depth)
    EvalDepth = z[found[0]]
    Kd19 = np.full(19, np.nan)
    fitted = np.full_like(profile, np.nan)
    n_bad = 0
    for i in range(19):
        if not np.all(np.isfinite(profile[:, i])):
            continue    # a wavelength with unusable samples gets no fit: stays NaN
        with warnings.catch_warnings(record=True) as caught:
            warnings.simplefilter("always")
            pQ = np.polyfit(z, profile[:, i], poly_deg)
        n_bad += len(caught) > 0
        fitted[:, i] = np.polyval(pQ, z)
        Kd19[i] = np.polyval(np.polyder(pQ), EvalDepth)   # the slope of the fitted curve
    return Kd19, fitted, z, n_bad


def Estimate_Kd_without_plots(filtered_light_profile, filtered_depth, Evaluation_depth, wl, poly_deg):
    """Kd at one depth, like Estimate_Kd but with no figure."""
    Kd19, _, _, n_bad = _fit_Kd(filtered_light_profile, filtered_depth, Evaluation_depth, poly_deg)
    _report_bad_fits(n_bad)
    return np.interp(wl, COPS_wl, Kd19)


def Estimate_Kd(filtered_light_profile, filtered_depth, Evaluation_depth, wl, poly_deg):
    """Estimates Kd at one depth from a light profile.

    Fits a polynomial of degree poly_deg to the light profile of each of the
    19 wavelengths (numpy.polyfit), and takes its slope at Evaluation_depth
    as Kd. Kd is then interpolated to the wavelengths in wl (numpy.interp).

    Figure, left: the light profile (black) and the fitted curves (colors).
    Figure, right: Kd as a function of wavelength.

    Returns Kd, one value for each wavelength in wl.
    """
    _show_figures_in_full()
    Kd19, fitted, z, n_bad = _fit_Kd(filtered_light_profile, filtered_depth, Evaluation_depth, poly_deg)
    _report_bad_fits(n_bad)
    profile = np.asarray(filtered_light_profile, dtype=float)
    Kd = np.interp(wl, COPS_wl, Kd19)

    colors = plt.cm.hsv(np.arange(19) / 19)
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(13, 6.5))
    for i in range(19):
        ax1.plot(profile[:, i], z, "k", linewidth=2)
        ax1.plot(fitted[:, i], z, linewidth=2, color=colors[i])
    ax1.set_ylabel("Depth [m]", fontsize=18)
    ax1.set_xlabel(r"$\ln \left(\frac{E_0}{E_d}\right)$", fontsize=18)
    ax1.invert_yaxis()
    ax1.set_box_aspect(1)

    ax2.plot(wl, Kd, linewidth=3)
    ax2.set_ylabel(r"Attenuation [$m^{-1}$]", fontsize=18)
    ax2.set_xlabel(r"$\lambda$", fontsize=18)
    ax2.set_box_aspect(1)
    for ax in (ax1, ax2):
        for side in ax.spines.values():
            side.set_linewidth(2)
    fig.tight_layout()
    return Kd


def KdVz(filtered_Light_profile, filtered_depth, wl, poly_deg):
    """Kd at every whole meter of the profile, shown as a depth-wavelength
    surface and as a top-down map.

    Returns Kdz, one row for each wavelength in wl and one column for each depth.
    """
    _show_figures_in_full()
    z_whole = np.round(np.asarray(filtered_depth, dtype=float).ravel())
    depths_of_Kd = np.arange(max(1, int(z_whole.min())), int(z_whole.max()) - 1 + 1)
    Nz = depths_of_Kd.size
    if Nz < 2:
        raise ValueError(
            "The Kd surface cannot be drawn: the profile goes only from %d to %d m. "
            "Use a larger depth range or a larger tilt limit." % (z_whole.min(), z_whole.max()))
    wl = np.asarray(wl, dtype=float)
    Kdz = np.full((wl.size, Nz), np.nan)        # [wavelength x depth]

    n_bad = 0
    for i in range(Nz):
        if not np.any(z_whole == depths_of_Kd[i]):
            continue    # no sample at this meter (removed by the tilt filter): stays NaN
        Kd19, _, _, bad = _fit_Kd(filtered_Light_profile, filtered_depth, depths_of_Kd[i], poly_deg)
        Kdz[:, i] = np.interp(wl, COPS_wl, Kd19)
        n_bad += bad
    _report_bad_fits(n_bad)

    X, Y = np.meshgrid(depths_of_Kd, wl)

    # 3D surface
    fig = plt.figure(figsize=(9, 7))
    ax = fig.add_subplot(projection="3d")
    ax.plot_surface(X, Y, np.ma.masked_invalid(Kdz), cmap="viridis", edgecolor="none")
    ax.set_xlabel("Depth [m]", fontsize=14)
    ax.set_ylabel("Wavelength [nm]", fontsize=14)
    ax.set_zlabel(r"$K_d(z, \lambda)$ $[m^{-1}]$", fontsize=14)
    ax.set_zlim(bottom=0)
    ax.view_init(elev=30, azim=-45)

    # Top-down map (meters with no sample stay empty)
    fig, ax = plt.subplots(figsize=(9, 6))
    step = wl[1] - wl[0] if wl.size > 1 else 1.0
    image = ax.imshow(np.ma.masked_invalid(Kdz), origin="lower", aspect="auto", cmap="viridis",
                      extent=[depths_of_Kd[0] - 0.5, depths_of_Kd[-1] + 0.5, wl[0] - step / 2, wl[-1] + step / 2])
    ax.set_xlabel("Depth [m]", fontsize=14)
    ax.set_ylabel("Wavelength [nm]", fontsize=14)
    ax.set_title(r"$K_d(\lambda, z)$", fontsize=16)
    fig.colorbar(image, ax=ax)
    return Kdz


def plot_uw_light_profile(Light_profile, filtered_depth):
    """Plots the light profile: one curve for each of the 19 wavelengths."""
    profile = np.asarray(Light_profile, dtype=float)
    depth = np.asarray(filtered_depth, dtype=float).ravel()
    colors = plt.cm.hsv(np.arange(19) / 19)
    fig, ax = plt.subplots(figsize=(7.5, 7.5))
    for i in range(19):
        ax.plot(profile[:, i], depth, linewidth=2, color=colors[i])
    ax.set_ylabel("Depth [m]", fontsize=18)
    ax.set_xlabel(r"$\ln \left(\frac{E_0}{E_d}\right)$", fontsize=18)
    ax.invert_yaxis()
    ax.set_box_aspect(1)
    for side in ax.spines.values():
        side.set_linewidth(2)
    fig.tight_layout()
