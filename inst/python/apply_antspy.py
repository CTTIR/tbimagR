"""Apply saved ANTs transforms to an image with ANTsPy (pip install antspyx).

Called by tbimagR::antspy_apply(). Use --interpolation genericLabel for
masks and label maps.
"""
import argparse
import sys


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--image", required=True)
    p.add_argument("--reference", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--interpolation", default="linear",
                   choices=["linear", "nearestNeighbor", "genericLabel"])
    p.add_argument("--transforms", nargs="+", required=True)
    a = p.parse_args()
    try:
        import ants
    except ImportError:
        sys.exit("ANTsPy is not installed: pip install antspyx")
    out = ants.apply_transforms(fixed=ants.image_read(a.reference),
                                moving=ants.image_read(a.image),
                                transformlist=a.transforms,
                                interpolator=a.interpolation)
    ants.image_write(out, a.output)


if __name__ == "__main__":
    main()
