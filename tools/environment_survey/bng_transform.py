"""Fail-closed OSGB36 / British National Grid horizontal coordinate adapter.

ETRS89 uses the OSTN15 grid as published by PROJ. Ordinary WGS84/OSM
longitude and latitude are treated as ETRS89 for mapping only, not
centimetre survey observations. Height is NOT transformed here: use
separately verified ODN heights with world_frame's existing origin/axes.
"""
from pathlib import Path
import hashlib
from osgeo import osr

GRID_NAME = "uk_os_OSTN15_NTv2_OSGBtoETRS.tif"
GRID_SHA256 = "5d6ed64d2119952c4c559fa1fccbc594b6520fc3ec3ef2fc10be13202c4384fa"
GRID_URL = "https://cdn.proj.org/" + GRID_NAME


def _verified_grid(path):
    p = Path(path).resolve()
    if not p.is_file():
        raise FileNotFoundError(f"Required pinned OSTN15 grid missing: {p}")
    with p.open("rb") as f:
        digest = hashlib.file_digest(f, "sha256").hexdigest()
    if digest != GRID_SHA256:
        raise ValueError(f"OSTN15 grid checksum mismatch: {p}")
    # Explicit path is mandatory; never use PROJ's optional @grid syntax.
    if any(c.isspace() or c in ',\"' for c in str(p)):
        raise ValueError("OSTN15 grid path must contain no spaces, commas, or quotes")
    return p


def _srs(epsg):
    s = osr.SpatialReference()
    if s.ImportFromEPSG(epsg):
        raise RuntimeError(f"Cannot import EPSG:{epsg}")
    s.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    return s


def coordinate_transforms(grid_path, *, geographic_epsg):
    """Return source SRS, BNG SRS, forward and reverse GDAL transformations.

    Only 4258 (ETRS89) and 4326 (WGS84 map coordinates assumed ETRS89)
    are supported. Public interface is lon,lat and E,N respectively.
    The explicit operation uses native source axes latitude,longitude;
    GDAL applies data-axis mapping before executing the pipeline.
    """
    if geographic_epsg not in (4258, 4326):
        raise ValueError("Declare EPSG:4258 or mapping-only EPSG:4326")
    grid = _verified_grid(grid_path)
    osr.UseExceptions()
    geo, bng = _srs(geographic_epsg), _srs(27700)
    operation = (
        "+proj=pipeline +step +proj=axisswap +order=2,1 "
        "+step +proj=unitconvert +xy_in=deg +xy_out=rad "
        f"+step +inv +proj=hgridshift +grids={grid} "
        "+step +proj=tmerc +lat_0=49 +lon_0=-2 +k=0.9996012717 "
        "+x_0=400000 +y_0=-100000 +ellps=airy"
    )
    def make(src, dst, reverse):
        opt = osr.CoordinateTransformationOptions()
        if not opt.SetOperation(operation, reverse):
            raise RuntimeError("GDAL rejected mandatory OSTN15 operation")
        tr = osr.CreateCoordinateTransformation(src, dst, opt)
        if tr is None:
            raise RuntimeError("Creation of mandatory OSTN15 operation failed")
        return tr
    return geo, bng, make(geo, bng, False), make(bng, geo, True)
