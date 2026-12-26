"""Découpe en trois calques les photos de l'outil « Collimateurs et mise au
point » (Découverte et Défi) : le premier plan, le milieu et le fond. L'appli les
superpose et floute chacun selon sa distance.

À lancer à la main, dans un environnement Python hors du dépôt :
    pip install numpy opencv-python-headless pillow
    python design/plans/decouper.py <originaux> <calques> [<contrôle>]

<originaux> contient les photos de `SCENES`, à télécharger à leur adresse
(celle du chat n'est pas publiée : une photo absente est passée) ;
<calques> reçoit `<photo>-avant.webp`, `-milieu.webp` et `-fond.webp`
(`assets/images/plans/` dans l'appli) ; <contrôle>, une planche par photo : le
point fait sur chaque plan. Un morceau oublié dans le mauvais plan s'y voit.

Les contours ont été relevés à la main, en pixels de l'original redressé :
`avant` à peu près, puis ajusté à l'image ; `avant_exact` au pixel près ;
`hors_avant` pour ce qui se voit au travers ; `branches`, l'axe d'une branche
et sa largeur (x, y, largeur) ; `milieu_ajuste`, comme `avant`, mais au milieu.
"""

import io
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import cv2
import numpy as np
from PIL import Image, ImageCms, ImageOps

# Grand côté du cadre, en px : avec le fond perdu, les calques font 798 × 1148
# ou 1197 × 847 px, sans arrondi.
GRAND_COTE = 1050
# Ce qu'un calque montre au-delà du cadre, en part de sa largeur : la même
# valeur que `VueTroisPlans.fondPerdu`.
FOND_PERDU = 0.07
QUALITE = 85

SCENES = {
    # https://pd.w.org/2026/12/4886b163b7aa6b0b8.16456368.jpeg — et non la
    # version « -rotated », privée de son profil de couleurs.
    'cloture': dict(
        fichier='cloture.jpeg', cadre=(1198, 2202, 1220), vertical=True, distances=(10, 40, 500),
        # Trois poteaux : celui du milieu, et un de chaque côté du cadre.
        avant_exact=[
            [(1789, 3483), (1806, 3480), (1828, 3529), (1829, 3536), (1837.5, 3662), (1842, 3760), (1847, 3855), (1849, 3930), (1849, 3964), (1836, 3976), (1818, 3985),
             (1802, 3966), (1799, 3955), (1795, 3860), (1791, 3760), (1787, 3662), (1781, 3536), (1780, 3520)],
        ],
        avant=[
            [(1152, 3502), (1166, 3502), (1179, 3543), (1181, 3700), (1179, 4032), (1133, 4032), (1137, 3700), (1140, 3543)],
            [(2434, 3463), (2446, 3463), (2465, 3500), (2492, 3713), (2511, 3878), (2489, 3892), (2470, 3887), (2445, 3650), (2425, 3500)],
        ],
        fils_avant=[
            ([(1100, 3542), (1140, 3542)], 3), ([(1179, 3541), (1783, 3525)], 3), ([(1829, 3521), (2427, 3488)], 3), ([(2464, 3487), (2512, 3484)], 3),
            ([(1100, 3661), (1137, 3655)], 3), ([(1180, 3646), (1783, 3622)], 3), ([(1829, 3618), (2440, 3582)], 3), ([(2478, 3572), (2512, 3567)], 3),
            ([(1100, 3753), (1137, 3750)], 3), ([(1181, 3749), (1788, 3722)], 3), ([(1837, 3718), (2448, 3679)], 3), ([(2490, 3673), (2512, 3672)], 3),
            ([(1180, 3850), (1793, 3820)], 3), ([(1843, 3816), (2458, 3771)], 3),
        ],
        # Le faîte des toits, puis ce qui dépasse sur le ciel : le pylône, ses
        # isolateurs, ses haubans et ses câbles.
        limite=[(1100, 3001), (1185, 2940), (1192, 2936), (1213, 2936), (1243, 2921), (1271, 2921), (1308, 2901), (1392, 2898), (1400, 2896), (1489, 2841),
                (1547, 2842), (1616, 2801), (1695, 2802), (1787, 2749), (2080, 2750), (2140, 2743), (2180, 2739), (2253, 2742), (2453, 2741), (2467, 2742), (2515, 2756)],
        fondu=1.5,
        milieu=[
            [(2176, 2121), (2187, 2110), (2196, 2110), (2209, 2121), (2246, 2378), (2253, 2435), (2273, 2590), (2302, 2830), (2266, 2830), (2232, 2590), (2212, 2435), (2203, 2382)],
            [(2144, 2166), (2152, 2151), (2175, 2125), (2180, 2140), (2156, 2163)],
            [(2205, 2134), (2235, 2136), (2285, 2145), (2304, 2151), (2304, 2165), (2285, 2162), (2235, 2155), (2205, 2148)],
            [(2230, 2364), (2263, 2364), (2263, 2381), (2230, 2381)],
            [(2256, 2650), (2296, 2650), (2296, 2665), (2256, 2665)],
        ],
        fils_milieu=[
            ([(2145, 2164), (2100, 2206), (1630, 2630)], 2), ([(2206, 2393), (2145, 2434), (1700, 2730)], 2),
            ([(2169, 2148), (2157, 2193), (2100, 2433), (1968, 2950)], 2), ([(2211, 2425), (2162, 2590), (2123, 2710), (2087, 2820)], 2),
            ([(2217, 2182), (2312, 2435), (2370, 2590), (2417, 2710), (2457, 2820)], 2), ([(2237, 2378), (2258, 2435), (2325, 2590), (2370, 2693), (2425, 2820)], 2),
            ([(2302, 2158), (2333, 2166), (2515, 2198)], 2), ([(2150, 2158), (2180, 2163), (2217, 2163), (2257, 2161), (2287, 2154), (2303, 2154)], 2),
            ([(2262, 2373), (2290, 2377), (2322, 2381), (2515, 2407)], 2), ([(2293, 2658), (2313, 2660), (2367, 2661), (2413, 2661), (2515, 2664)], 2),
            ([(2291, 2630), (2291, 2655), (2300, 2655), (2309, 2648), (2310, 2630)], 2), ([(2246, 2690), (2225, 2702), (2213, 2713), (2190, 2729), (2170, 2741)], 2),
        ],
    ),
    # https://pd.w.org/2026/12/5756b1811219e3699.65212654.jpg
    'riziere': dict(
        fichier='riziere.jpg', cadre=(1000, 1010, 2688), vertical=False, distances=(8, 30, 5000),
        avant=[
            [(2410, 1965), (2450, 1915), (2500, 1870), (2560, 1835), (2620, 1805), (2700, 1790), (2800, 1773), (2900, 1770), (3000, 1773), (3080, 1783), (3150, 1800),
             (3215, 1830), (3280, 1875), (3200, 1850), (3130, 1830), (3050, 1845), (3020, 1868), (2960, 1880), (2900, 1880), (2830, 1888), (2815, 1895), (2790, 1900),
             (2700, 1905), (2665, 1925), (2650, 1900), (2630, 1920), (2560, 1960), (2480, 1997), (2460, 1990)],
            [(3130, 1800), (3230, 1805), (3270, 1810), (3250, 1835), (3280, 1860), (3180, 1875), (3120, 1880), (3080, 1910), (3040, 1940), (3000, 1965), (2960, 1985),
             (2920, 2025), (2880, 2015), (2855, 1990), (2860, 1950), (2880, 1915), (2920, 1890), (2990, 1880), (3060, 1855), (3100, 1840)],
            [(3190, 1840), (3230, 1850), (3300, 1920), (3350, 1990), (3380, 2050), (3420, 2130), (3430, 2180), (3390, 2190), (3370, 2110), (3330, 2010), (3270, 1930)],
            [(3275, 1708), (3350, 1685), (3420, 1660), (3490, 1637), (3550, 1637), (3600, 1655), (3660, 1705), (3720, 1760), (3760, 1800), (3790, 1850), (3835, 1900),
             (3800, 1945), (3750, 1965), (3700, 1970), (3650, 1950), (3600, 1925), (3550, 1880), (3500, 1840), (3460, 1800), (3430, 1795), (3400, 1815), (3310, 1810),
             (3305, 1790), (3330, 1765), (3290, 1755)],
            [(3372, 1815), (3395, 1815), (3402, 1900), (3410, 2000), (3430, 2100), (3445, 2160), (3480, 2098), (3492, 2098), (3482, 2160), (3450, 2200), (3420, 2170),
             (3385, 2050), (3375, 1950)],
            [(3430, 2060), (3480, 1990), (3560, 1910), (3620, 1930), (3700, 1970), (3780, 1960), (3830, 1900), (3800, 1850), (3850, 1860), (3880, 1880), (3870, 1980),
             (3700, 2010), (3650, 2020), (3640, 2060), (3600, 2065), (3560, 2075), (3530, 2090), (3500, 2098), (3470, 2095), (3440, 2080)],
            [(3770, 1820), (3850, 1800), (3930, 1798), (4000, 1800), (4000, 2020), (3950, 2020), (3900, 1990), (3945, 2095), (3840, 2060), (3770, 2065), (3755, 2050),
             (3800, 2010), (3860, 1950), (3830, 1900)],
            [(3330, 2090), (3345, 2095), (3400, 2160), (3470, 2150), (3480, 2280), (3520, 2400), (3540, 2500), (3570, 2640), (3620, 2760), (3680, 2900), (3710, 3000),
             (3610, 3000), (3580, 2900), (3550, 2780), (3510, 2650), (3505, 2540), (3430, 2400), (3400, 2290), (3390, 2200)],
            [(3330, 2300), (3345, 2240), (3370, 2210), (3440, 2160), (3480, 2150), (3560, 2135), (3600, 2155), (3680, 2165), (3710, 2200), (3730, 2240), (3700, 2260),
             (3640, 2245), (3590, 2220), (3560, 2180), (3530, 2175), (3480, 2210), (3440, 2260), (3400, 2290)],
            [(3205, 2635), (3220, 2510), (3225, 2490), (3300, 2475), (3390, 2425), (3470, 2405), (3600, 2397), (3650, 2410), (3685, 2440), (3640, 2470), (3580, 2515),
             (3500, 2540), (3450, 2560), (3400, 2590), (3330, 2605), (3300, 2630), (3250, 2650)],
            [(3660, 1970), (3720, 2020), (3760, 2150), (3790, 2270), (3775, 2300), (3720, 2150), (3680, 2040)],
            [(3765, 2320), (3785, 2290), (3830, 2265), (3880, 2280), (3900, 2310), (4000, 2150), (4000, 2420), (3950, 2470), (3900, 2485), (3860, 2490), (3870, 2570),
             (3900, 2500), (3960, 2480), (4000, 2475), (4000, 2600), (3940, 2560), (3900, 2600), (3890, 2680), (3920, 2780), (3970, 3000), (3850, 3000), (3840, 2820),
             (3825, 2700), (3820, 2560), (3810, 2420), (3775, 2360)],
            [(3850, 2250), (3860, 2210), (3930, 2140), (4000, 2070), (4000, 2110), (3950, 2180), (3900, 2240), (3870, 2270)],
            [(3503, 2560), (3500, 2700), (3515, 2860), (3530, 2870), (3548, 2800), (3545, 2650)],
            [(3905, 1505), (3990, 1485), (4000, 1490), (4000, 1600), (3965, 1600), (3945, 1570)],
        ],
        # Pétioles, tiges, bord droit du tronc et feuille repliée.
        avant_exact=[
            [(3700, 2259), (3716, 2264), (3733, 2290), (3751, 2311), (3766, 2328), (3781, 2352), (3797, 2376), (3809, 2398), (3815, 2413), (3802, 2434), (3791, 2412),
             (3779, 2388), (3768, 2362), (3757, 2341), (3737, 2315), (3715, 2284)],
            [(3658, 2447), (3666, 2448), (3686, 2461), (3710, 2476), (3730, 2491), (3740, 2500), (3756, 2513), (3767, 2524), (3767, 2518), (3771, 2520), (3781, 2537),
             (3788, 2549), (3804, 2569), (3817, 2590), (3825, 2600), (3825, 2640), (3815, 2640), (3809, 2622), (3799, 2599), (3787, 2575), (3773, 2555), (3761, 2543),
             (3745, 2525), (3731, 2510), (3717, 2498), (3697, 2482), (3677, 2467), (3658, 2458)],
            [(3655, 2434), (3672, 2437), (3685, 2436), (3685, 2439), (3674, 2444), (3655, 2448)],
            [(3336, 2196), (3340, 2193), (3351, 2195), (3373, 2210), (3368, 2212), (3354, 2207), (3343, 2202), (3344, 2242), (3342, 2266), (3339, 2250), (3337, 2235)],
            [(3347, 2302), (3356, 2303), (3358, 2325), (3363, 2351), (3367, 2379), (3370, 2401), (3373, 2413), (3368, 2411), (3362, 2401), (3356, 2361), (3349, 2321)],
            [(3540, 2526), (3550, 2526), (3551, 2542), (3556, 2550), (3562, 2560), (3571, 2572), (3577, 2585), (3582, 2592), (3586, 2605), (3587, 2617), (3591, 2626),
             (3597, 2634), (3603, 2638), (3608, 2647), (3612, 2667), (3613, 2675), (3617, 2692), (3620, 2710), (3625, 2727), (3630, 2742), (3635, 2762), (3641, 2780),
             (3648, 2797), (3630, 2800), (3600, 2720), (3560, 2620)],
            [(3298, 1801), (3309, 1787), (3316, 1778), (3322, 1773), (3328, 1766), (3336, 1759), (3341, 1757), (3365, 1772), (3368, 1821), (3356, 1822), (3345, 1820),
             (3338, 1816), (3333, 1813), (3319, 1810), (3312, 1806), (3309, 1801)],
        ],
        fils_avant=[([(3360, 2290), (3362, 2298), (3357, 2303), (3351, 2304)], 2), ([(3724, 2538), (3744, 2543), (3768, 2551)], 2), ([(3803, 2569), (3821, 2582)], 2)],
        # Ce qu'on voit entre les feuilles et les tiges : la maison, la colline
        # et la rizière.
        hors_avant=[
            [(3393, 1828), (3394, 1880), (3395, 1940), (3397, 1990), (3400, 2008), (3425, 2008), (3430, 1950), (3430, 1828)],
            [(3256, 1873), (3272, 1890), (3292, 1916), (3312, 1945), (3326, 1968), (3341, 1991), (3350, 2006), (3362, 2028), (3371, 2050), (3374, 2005), (3372, 1950),
             (3372, 1880), (3373, 1828), (3290, 1845), (3284, 1866), (3262, 1872)],
            [(3205, 1875), (3214, 1877), (3236, 1903), (3251, 1919), (3268, 1939), (3288, 1964), (3308, 1989), (3324, 2012), (3290, 2012), (3200, 1900)],
            [(2636, 1896), (2644, 1891), (2657, 1931), (2634, 1931), (2638, 1922), (2636, 1905)],
            [(2609, 1941), (2612, 1936), (2618, 1931), (2626, 1928), (2633, 1928), (2636, 1931), (2636, 1945), (2609, 1945)],
            [(2395, 1964), (2409, 1963), (2419, 1951), (2431, 1941), (2444, 1933), (2457, 1921), (2484, 1899), (2509, 1878), (2535, 1861), (2559, 1849), (2584, 1834),
             (2607, 1821), (2629, 1811), (2660, 1804), (2660, 1780), (2395, 1780)],
            [(2545, 1975), (2551, 1971), (2566, 1963), (2576, 1955), (2591, 1947), (2604, 1945), (2610, 1944), (2612, 1965), (2575, 1985), (2545, 1985)],
            [(2788, 1890), (2805, 1878), (2809, 1898), (2811, 1904), (2770, 1910), (2781, 1905), (2786, 1898)],
            [(2817, 1892), (2839, 1880), (2847, 1877), (2857, 1878), (2886, 1882), (2908, 1884), (2906, 1890), (2899, 1899), (2884, 1913), (2867, 1930), (2869, 1941),
             (2867, 1950), (2840, 1950), (2840, 1915), (2815, 1915), (2815, 1904), (2826, 1902), (2820, 1896)],
            [(3036, 1947), (3046, 1939), (3060, 1927), (3070, 1925), (3078, 1934), (3078, 1955), (3036, 1955)],
            [(3170, 1799), (3195, 1807), (3205, 1812), (3235, 1812), (3273, 1814), (3273, 1795), (3170, 1790)],
            [(3297, 1761), (3304, 1760), (3322, 1746), (3335, 1753), (3339, 1757), (3335, 1761), (3300, 1765)],
            [(3490, 1842), (3507, 1858), (3521, 1862), (3535, 1863), (3542, 1870), (3553, 1881), (3564, 1888), (3567, 1892), (3559, 1897), (3543, 1908), (3539, 1919),
             (3529, 1934), (3533, 1940), (3521, 1948), (3507, 1958), (3480, 1958), (3480, 1842)],
            [(3344, 2203), (3354, 2208), (3366, 2213), (3353, 2214), (3349, 2225), (3346, 2238)],
            [(3768, 2328), (3775, 2332), (3779, 2340), (3791, 2350), (3796, 2362), (3798, 2376), (3782, 2351)],
            [(3790, 2549), (3806, 2569), (3818, 2589), (3820, 2594), (3820, 2580), (3822, 2557), (3824, 2540), (3826, 2520), (3780, 2520), (3782, 2537)],
        ],
        # Le haut des épis, et le pied du buisson.
        limite=[(0, 2030), (1175, 2031), (1195, 2024), (1480, 2022), (1520, 2016), (1700, 2012), (1845, 2012), (1856, 2044), (1880, 2052), (1918, 2049), (1935, 2041),
                (1985, 2039), (2012, 2034), (2400, 2034), (2700, 2036), (2800, 2034), (2850, 2020), (2950, 2010), (3100, 2007), (4000, 2005)],
        fondu=5, efface=8,
    ),
    # https://pd.w.org/2025/12/5536954df958a74d2.18220447.jpg
    'drapeaux': dict(
        fichier='drapeaux.jpg', cadre=(1360, 2144, 1100), vertical=True, distances=(10, 20, 60),
        avant=[
            [(1000, 3160), (1080, 3133), (1180, 3133), (1290, 3135), (1340, 3112), (1395, 3108), (1420, 3170), (1400, 3180), (1370, 3170), (1360, 3225), (1320, 3215),
             (1300, 3225), (1270, 3235), (1150, 3230), (1080, 3220), (1000, 3205)],
            [(1262, 3237), (1400, 3255), (1620, 3250), (1632, 3290), (1620, 3330), (1625, 3400), (1590, 3450), (1600, 3520), (1585, 3560), (1545, 3565), (1535, 3490),
             (1490, 3475), (1430, 3460), (1350, 3470), (1335, 3455), (1300, 3380), (1285, 3300)],
            [(1625, 3285), (1660, 3250), (1710, 3212), (1760, 3205), (1830, 3218), (1880, 3240), (1930, 3270), (1960, 3300), (1960, 3370), (1945, 3420), (1920, 3425),
             (1910, 3390), (1870, 3360), (1800, 3330), (1700, 3300)],
            [(1955, 3313), (2100, 3310), (2255, 3298), (2262, 3350), (2265, 3450), (2262, 3510), (2235, 3495), (2180, 3540), (2100, 3548), (2030, 3525), (2012, 3515),
             (2005, 3470), (1985, 3400)],
            [(2250, 3295), (2400, 3262), (2520, 3238), (2560, 3270), (2600, 3330), (2630, 3440), (2640, 3520), (2600, 3580), (2550, 3620), (2440, 3662), (2420, 3610),
             (2385, 3520), (2360, 3440), (2310, 3360)],
            [(2570, 3200), (2590, 3195), (2698, 3195), (2700, 4000), (2572, 4000)],
        ],
        fils_avant=[
            ([(1000, 3185), (1420, 3180), (1480, 3190), (1560, 3192), (1650, 3199), (1750, 3200), (1850, 3200), (1950, 3202), (2050, 3210), (2140, 3220), (2250, 3222),
              (2350, 3228), (2450, 3228), (2530, 3228), (2570, 3215)], 6),
            ([(1000, 3370), (1040, 3372), (1120, 3382), (1230, 3391), (1310, 3396)], 6),
            ([(1620, 3410), (1700, 3405), (1790, 3405), (1850, 3418), (1920, 3425), (1985, 3430), (2000, 3440)], 6), ([(2262, 3445), (2340, 3443), (2370, 3443)], 6),
            ([(1000, 3530), (1140, 3535), (1250, 3540), (1340, 3548), (1440, 3555), (1540, 3562), (1640, 3575), (1700, 3577), (1800, 3583), (1850, 3590), (1900, 3590),
              (2000, 3586), (2080, 3592), (2150, 3598), (2250, 3592), (2350, 3595), (2420, 3600)], 6),
        ],
        # Le sol est continu entre la prairie et l'animal : un fondu large.
        limite=[(0, 2712), (3000, 2712)], fondu=42, sol_continu=True,
    ),
    # Photo d'Emmanuel Enkirche, tous droits réservés, non publiée.
    'branche': dict(
        fichier='chat.jpg', cadre=(630, 1727, 1530), vertical=False, distances=(12, 15, 40), focale=400, n=5.6,
        avant=[], fils_avant=[],
        branches=[
            [(480, 2489, 16), (571, 2470, 16), (659, 2450, 16), (748, 2430, 16), (837, 2404, 16), (879, 2389, 14), (923, 2375, 13), (1008, 2342, 13), (1092, 2305, 14), (1133, 2286, 15),
             (1175, 2272, 14), (1219, 2266, 13), (1310, 2254, 14), (1400, 2236, 14), (1445, 2226, 14), (1488, 2212, 16), (1533, 2202, 14), (1577, 2190, 18), (1600, 2190, 14), (1622, 2191, 11),
             (1667, 2188, 12), (1713, 2179, 13), (1756, 2166, 13), (1800, 2153, 14), (1845, 2139, 14), (1885, 2121, 12)],
            [(480, 2415, 30), (515, 2389, 26), (545, 2370, 20), (606, 2332, 18), (664, 2291, 18), (691, 2271, 16)],
            [(486, 2154, 18), (511, 2132, 17), (537, 2111, 15), (569, 2102, 12), (602, 2092, 11), (636, 2085, 12), (668, 2075, 8), (733, 2052, 7), (796, 2025, 7), (830, 2021, 6)],
            [(1160, 2262, 16), (1170, 2213, 12), (1197, 2130, 12), (1225, 2049, 11), (1240, 2008, 9), (1256, 1968, 7)],
            [(501, 2372, 15), (508, 2330, 16), (511, 2260, 17), (494, 2240, 14), (478, 2217, 13)],
            [(526, 2404, 14), (539, 2417, 13), (563, 2424, 12), (612, 2425, 13), (632, 2427, 13), (648, 2440, 10)],
            [(845, 2405, 12), (860, 2424, 10), (884, 2433, 9), (907, 2438, 8), (935, 2443, 6)],
            [(502, 2873, 14), (529, 2854, 11), (549, 2826, 10), (567, 2796, 11), (579, 2765, 10), (586, 2731, 7), (590, 2698, 6), (596, 2664, 6), (595, 2632, 5)],
            [(676, 2870, 9), (702, 2841, 8), (722, 2809, 7), (738, 2776, 7)],
            [(1518, 2878, 14), (1543, 2844, 13), (1570, 2810, 11), (1595, 2776, 10), (1620, 2741, 9), (1645, 2700, 8), (1688, 2634, 8)],
            [(1487, 2208, 14), (1501, 2196, 9), (1530, 2167, 7), (1543, 2152, 6)],
            [(1586, 2184, 16), (1588, 2166, 9), (1590, 2152, 7), (1593, 2138, 7)],
            [(528, 2100, 11), (523, 2070, 10), (509, 2034, 9), (495, 2004, 7), (478, 1965, 6)],
        ],
        # Le muret : son bloc du haut, son arête, puis son bout à droite.
        limite=[(470, 1598), (600, 1605), (832, 1624), (836, 1640), (843, 1700), (850, 1800), (855, 1850), (862, 1925), (870, 1925), (900, 1940), (950, 1948), (1000, 1955),
                (1060, 1960), (1110, 1955), (1160, 1958), (1250, 1968), (1300, 1973), (1390, 1975), (1400, 1983), (1408, 2150), (1413, 2310), (1580, 2285), (1590, 2262),
                (1605, 2250), (1640, 2246), (1690, 2246), (1715, 2250), (1740, 2262), (1760, 2280), (1775, 2310), (1780, 2380), (1787, 2460), (1790, 2560), (1790, 2680),
                (1795, 2760), (1800, 2890), (1801, 2990), (2320, 2990)],
        fondu=1.5,
        milieu_ajuste=[
            [(1268, 1972), (1285, 1945), (1300, 1915), (1330, 1890), (1365, 1880), (1390, 1868), (1410, 1860), (1440, 1858), (1465, 1868), (1490, 1872), (1520, 1885), (1540, 1900),
             (1570, 1903), (1600, 1905), (1615, 1915), (1640, 1920), (1660, 1910), (1698, 1898), (1690, 1920), (1675, 1945), (1685, 1975), (1690, 2000), (1690, 2040), (1685, 2055),
             (1675, 2068), (1668, 2090), (1665, 2115), (1660, 2140), (1652, 2170), (1642, 2200), (1628, 2230), (1608, 2252), (1590, 2262), (1585, 2295), (1400, 2325), (1395, 1990)],
        ],
        # Entre le bloc et le chat, puis sous la patte : pas de trou.
        milieu=[
            [(1392, 1980), (1425, 1985), (1440, 2040), (1450, 2320), (1400, 2325)],
            [(1560, 2240), (1610, 2240), (1604, 2262), (1585, 2300), (1555, 2300)],
        ],
        efface=9,
        fond_prolonge=True,
    ),
}


def ouvrir(chemin):
    """Photo redressée et en sRGB (un iPhone enregistre en Display P3), BVR."""
    im = Image.open(chemin)
    profil = im.info.get('icc_profile')
    im = ImageOps.exif_transpose(im)
    if profil:
        im = ImageCms.profileToProfile(
            im, ImageCms.ImageCmsProfile(io.BytesIO(profil)), ImageCms.createProfile('sRGB'), outputMode='RGB')
    return cv2.cvtColor(np.asarray(im.convert('RGB')), cv2.COLOR_RGB2BGR)


def disque(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def etendre(propre, poids, portees=(1, 3, 9, 27, 81)):
    """Prolonge de proche en proche une image connue là où [poids] vaut 1 ;
    [propre] est déjà multipliée par [poids]."""
    etendue, total = propre.copy(), poids.copy()
    for sigma in portees:
        k = .001 ** sigma if sigma < 9 else 1e-30
        total += k * cv2.GaussianBlur(poids, (0, 0), sigma)
        etendue += k * cv2.GaussianBlur(propre, (0, 0), sigma)
    return etendue / np.maximum(total, 1e-38)[..., None]


class Decoupe:
    """Une photo, à sa définition d'origine, sur son cadre et le fond perdu."""

    def __init__(self, photo, scene):
        self.scene = scene
        x, y, largeur = scene['cadre']
        hauteur = largeur * 1.5 if scene['vertical'] else largeur / 1.5
        marge = FOND_PERDU * largeur
        self.zone = (x - marge, y - marge, x + largeur + marge, y + hauteur + marge)
        self.echelle = GRAND_COTE / max(largeur, hauteur)
        self.taille = tuple(round((b - a) * self.echelle) for a, b in ((self.zone[0], self.zone[2]), (self.zone[1], self.zone[3])))
        # Fenêtre un peu plus large que la zone ; en miroir là où la photo finit.
        bord = 40
        self.x, self.y = int(self.zone[0]) - bord, int(self.zone[1]) - bord
        x2, y2 = int(self.zone[2]) + bord, int(self.zone[3]) + bord
        h, w = photo.shape[:2]
        dedans = photo[max(0, self.y):min(h, y2), max(0, self.x):min(w, x2)]
        self.photo = cv2.copyMakeBorder(
            dedans, max(0, -self.y), max(0, y2 - h), max(0, -self.x), max(0, x2 - w), cv2.BORDER_REFLECT_101)
        self.h, self.w = self.photo.shape[:2]

    def points(self, contour):
        return np.round(np.asarray(contour, np.float32) - (self.x, self.y)).astype(np.int32)

    def remplir(self, contours, fils=()):
        m = np.zeros((self.h, self.w), np.uint8)
        for c in contours:
            cv2.fillPoly(m, [self.points(c)], 255)
        for c, demi_epaisseur in fils:
            cv2.polylines(m, [self.points(c)], False, 255, 2 * demi_epaisseur)
        return m

    def tracer(self, branches):
        """Branches de largeur variable : (x, y, largeur) le long de l'axe."""
        m = np.zeros((self.h, self.w), np.uint8)
        for b in branches:
            b = np.asarray(b, np.float32) - (self.x, self.y, 0)
            for (x1, y1, l1), (x2, y2, l2) in zip(b, b[1:]):
                n = np.array([y1 - y2, x2 - x1]) / np.hypot(x2 - x1, y2 - y1) / 2
                bord = [(x1, y1) + n * l1, (x2, y2) + n * l2, (x2, y2) - n * l2, (x1, y1) - n * l1]
                cv2.fillPoly(m, [np.round(bord).astype(np.int32)], 255)
                cv2.circle(m, (round(x2), round(y2)), round(l2 / 2), 255, -1)
        return m

    def affiner(self, contours, dehors, dedans):
        """Ajuste chaque contour à l'image, de [dehors] px au plus vers
        l'extérieur et de [dedans] vers l'intérieur."""
        m = self.remplir(contours)
        ys, xs = np.nonzero(cv2.dilate(m, disque(dehors + 30)))
        coupe = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        image, m0 = self.photo[coupe], m[coupe]
        etat = np.full(m0.shape, cv2.GC_BGD, np.uint8)
        etat[cv2.dilate(m0, disque(dehors)) > 0] = cv2.GC_PR_BGD
        etat[m0 > 0] = cv2.GC_PR_FGD
        etat[cv2.erode(m0, disque(dedans)) > 0] = cv2.GC_FGD
        cv2.setRNGSeed(1)  # même résultat à chaque passage
        cv2.grabCut(image, etat, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
        m[coupe] = np.where((etat == cv2.GC_FGD) | (etat == cv2.GC_PR_FGD), 255, 0)
        return m

    def masques_avant(self):
        """Le premier plan, puis ses fils, trop fins pour en séparer le bord."""
        s = self.scene
        contours = np.maximum(self.remplir(s.get('avant_exact', [])), self.tracer(s.get('branches', [])))
        if s['avant']:
            contours = np.maximum(contours, self.affiner(s['avant'], 14, 8))
        contours[self.remplir(s.get('hors_avant', [])) > 0] = 0
        return contours, self.remplir([], s['fils_avant'])

    def rampe(self):
        """1 sous la limite entre le milieu et le fond, 0 au-dessus."""
        limite = np.asarray(self.scene['limite'], np.float32)
        self.limite = np.interp(np.arange(self.w) + self.x, limite[:, 0], limite[:, 1]) - self.y
        a = np.clip((np.arange(self.h)[:, None] - self.limite) / (2 * self.scene['fondu']) + .5, 0, 1)
        return a * a * (3 - 2 * a)

    def reduire(self, canal, filtre=Image.Resampling.HAMMING):
        zone = tuple(v - (self.x, self.y)[i % 2] for i, v in enumerate(self.zone))
        return np.asarray(Image.fromarray(canal.astype(np.float32), 'F').resize(self.taille, filtre, box=zone))

    def calque(self, image, opacite, sur=None):
        """Calque réduit. Au bord d'un contour, la couleur vient de [sur], les
        pixels qui sont à coup sûr dans le plan : jamais un liseré de ce qu'il
        y a derrière."""
        a = np.clip(self.reduire(opacite), 0, 1)
        couleur = np.dstack([self.reduire(image[..., i], Image.Resampling.LANCZOS) for i in range(3)])
        if sur is not None:
            sur = sur.astype(np.float32)
            poids = self.reduire(sur)
            propre = np.dstack([self.reduire(image[..., i] * sur) for i in range(3)])
            couleur = np.where((a > .995)[..., None], couleur, etendre(propre, poids))
        return np.dstack([np.clip(couleur, 0, 255), a * 255]).round().astype(np.uint8)

    def calques(self):
        s = self.scene
        contours, fils = self.masques_avant()
        avant = np.maximum(contours, fils)
        sur_avant = (cv2.erode(contours, disque(2)) > 0) | (fils > 0)
        # Derrière, l'image se reconstruit à partir de ce qui l'entoure, au-delà
        # du liseré que l'appareil dessine autour des contours (`efface`, en px).
        sans_avant = cv2.inpaint(self.photo, cv2.dilate(avant, disque(s.get('efface', 5))), 7, cv2.INPAINT_TELEA)

        # Milieu : sous la limite, et ce qui en dépasse.
        rampe = self.rampe()
        contours, fils = self.remplir(s.get('milieu', [])), self.remplir([], s.get('fils_milieu', []))
        if 'milieu_ajuste' in s:
            contours = np.maximum(contours, self.affiner(s['milieu_ajuste'], 4, 8))
        dessus = np.maximum(contours, fils)
        milieu = np.maximum(rampe, dessus / 255)
        lignes = np.arange(self.h)[:, None]
        if s.get('sol_continu'):
            sur_milieu, fond = None, sans_avant
            cache = self.limite + s['fondu'] + 90
        else:
            sur_milieu = (cv2.erode(np.maximum(contours, (rampe > .99) * np.uint8(255)), disque(2)) > 0) | (fils > 0)
        if s.get('fond_prolonge'):
            # Le milieu cache aussi le fond de côté : il se prolonge de partout.
            vu = (cv2.dilate((milieu > .01) * np.uint8(255), disque(4)) == 0).astype(np.float32)
            flou = etendre(sans_avant * vu[..., None], vu, (1, 3, 9, 27, 81, 243))
            fond = np.where(vu[..., None] > 0, sans_avant, flou).astype(np.uint8)
            cache = np.full(self.w, self.h * 2.)
        elif not s.get('sol_continu'):
            # Derrière le milieu, le bas du fond se prolonge en s'adoucissant :
            # seul le flou le montre.
            fond = cv2.inpaint(sans_avant, cv2.dilate(dessus, disque(3)), 5, cv2.INPAINT_TELEA)
            cache = self.limite - 2 * s['fondu'] - 3
            bas = np.maximum(1, cache.astype(int))
            for x in range(self.w):
                fond[bas[x]:, x] = fond[bas[x] - 1, x]
            t = np.clip((lignes - cache) / 6, 0, 1)[..., None]
            fond = (fond * (1 - t) + cv2.GaussianBlur(fond, (0, 0), 14) * t).astype(np.uint8)
        # Plus bas, tout est caché : un aplat doux pèse moins lourd.
        t = np.clip((lignes - cache) / 90, 0, 1)[..., None]
        fond = (fond * (1 - t) + cv2.GaussianBlur(fond, (0, 0), 40) * t).astype(np.uint8)
        return [self.calque(self.photo, cv2.GaussianBlur(avant / 255., (0, 0), .8), sur_avant),
                self.calque(sans_avant, cv2.GaussianBlur(milieu, (0, 0), .8), sur_milieu),
                self.calque(fond, np.ones((self.h, self.w)))]


def tache(scene, point, plan):
    """Tache de flou, en part de la largeur du cadre (200 mm, f/4, sauf
    indication)."""
    s, d = point * 1000, plan * 1000
    focale, n = scene.get('focale', 200.), scene.get('n', 4.)
    return focale * focale / (n * (s - focale)) * abs(1 - s / d) / (24 if scene['vertical'] else 36)


def rendu(calques, taches):
    """Superposition comme dans l'appli ; [taches] en px. Rend le cadre."""
    marge = calques[0].shape[1] * FOND_PERDU / (1 + 2 * FOND_PERDU)
    image = None
    for c, t in reversed(list(zip(calques, taches))):
        a = c[..., 3:].astype(np.float32) / 255
        c = np.dstack([c[..., :3] * a, a])
        if t >= .4:
            c = cv2.GaussianBlur(c, (0, 0), t / 4, borderType=cv2.BORDER_CONSTANT)
        image = c[..., :3] if image is None else c[..., :3] + image * (1 - c[..., 3:])
    m = int(np.ceil(marge))
    return np.clip(image[m:-m, m:-m], 0, 255).round().astype(np.uint8)


def traiter(nom, originaux, sortie, controle):
    scene = SCENES[nom]
    decoupe = Decoupe(ouvrir(os.path.join(originaux, scene['fichier'])), scene)
    calques = decoupe.calques()
    poids = []
    for quoi, c in zip(('avant', 'milieu', 'fond'), calques):
        chemin = os.path.join(sortie, f'{nom}-{quoi}.webp')
        rvb = cv2.cvtColor(c, cv2.COLOR_BGRA2RGBA) if quoi != 'fond' else cv2.cvtColor(c[..., :3], cv2.COLOR_BGR2RGB)
        Image.fromarray(rvb).save(chemin, quality=QUALITE, method=6)
        poids.append(os.path.getsize(chemin) // 1024)
    # Les fichiers relus, sans flou, doivent redonner la photo.
    relus = []
    for quoi in ('avant', 'milieu', 'fond'):
        im = np.asarray(Image.open(os.path.join(sortie, f'{nom}-{quoi}.webp')).convert('RGBA'))
        relus.append(cv2.cvtColor(im, cv2.COLOR_RGBA2BGRA))
    plein = decoupe.calque(decoupe.photo, np.ones((decoupe.h, decoupe.w)))
    photo = rendu([plein], [0])
    ecart = np.abs(rendu(relus, (0, 0, 0)).astype(int) - photo)
    if controle:
        largeur = photo.shape[1]
        vues = [photo]
        for point in scene['distances']:
            vues.append(rendu(relus, [tache(scene, point, d) * largeur for d in scene['distances']]))
        bande = np.full((photo.shape[0], 12, 3), 255, np.uint8)
        cv2.imwrite(os.path.join(controle, f'{nom}.png'), np.hstack([v for vue in vues for v in (vue, bande)][:-1]))
        cv2.imwrite(os.path.join(controle, f'{nom}-ecart.png'), np.clip(ecart * 8, 0, 255).astype(np.uint8))
    return (f'{nom} : {decoupe.taille[0]} × {decoupe.taille[1]} px, {poids} Ko, écart avec la photo sans flou : '
            f'{ecart.mean():.2f} niveau en moyenne, {(ecart.max(axis=2) > 24).mean() * 100:.2f} % des pixels au-delà de 24')


if __name__ == '__main__':
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    originaux, sortie = sys.argv[1:3]
    controle = sys.argv[3] if len(sys.argv) == 4 else None
    for dossier in filter(None, (sortie, controle)):
        os.makedirs(dossier, exist_ok=True)
    with ProcessPoolExecutor() as bassin:
        noms = [n for n, s in SCENES.items() if os.path.exists(os.path.join(originaux, s['fichier']))]
        for ligne in bassin.map(traiter, noms, *([v] * len(noms) for v in (originaux, sortie, controle))):
            print(ligne)
