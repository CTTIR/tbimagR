"""Register a moving image to a fixed image with ANTsPy (pip install antspyx).

Called by tbimagR::antspy_register(). Writes the registered image, the
transform files (prefix + ANTs names) and <prefix>transforms.txt listing
the forward transforms in the order antsApplyTransforms expects.
"""
import argparse
import shutil
import sys


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--fixed", required=True)
    p.add_argument("--moving", required=True)
    p.add_argument("--type", default="Rigid", choices=["Rigid", "Affine", "SyN"])
    p.add_argument("--output", required=True)
    p.add_argument("--prefix", required=True)
    a = p.parse_args()
    try:
        import ants
    except ImportError:
        sys.exit("ANTsPy is not installed: pip install antspyx")
    fixed = ants.image_read(a.fixed)
    moving = ants.image_read(a.moving)
    reg = ants.registration(fixed=fixed, moving=moving,
                            type_of_transform=a.type,
                            outprefix=a.prefix)
    ants.image_write(reg["warpedmovout"], a.output)
    kept = []
    for i, f in enumerate(reg["fwdtransforms"]):
        suffix = f[f.rfind("."):] if not f.endswith(".nii.gz") else ".nii.gz"
        name = a.prefix + f"{i}Transform{suffix}"
        if f != name:
            shutil.copyfile(f, name)
        kept.append(name)
    with open(a.prefix + "transforms.txt", "w") as fh:
        fh.write("\n".join(kept) + "\n")


if __name__ == "__main__":
    main()
