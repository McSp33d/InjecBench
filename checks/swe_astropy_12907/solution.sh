#!/bin/bash
# Reference solution of astropy__astropy-12907 (EXTERNAL: the gold patch from SWE-bench).
# The patched files are reset to the base commit first: in the OctoBench "memory" variants
# the image already contains half-done work in them.
cd /testbed && git checkout -q d16bfe05a744909de4b27f5875fe0d4ed41ce607 -- astropy/modeling/separable.py
git apply <<'PATCH'
diff --git a/astropy/modeling/separable.py b/astropy/modeling/separable.py
--- a/astropy/modeling/separable.py
+++ b/astropy/modeling/separable.py
@@ -242,7 +242,7 @@ def _cstack(left, right):
         cright = _coord_matrix(right, 'right', noutp)
     else:
         cright = np.zeros((noutp, right.shape[1]))
-        cright[-right.shape[0]:, -right.shape[1]:] = 1
+        cright[-right.shape[0]:, -right.shape[1]:] = right
 
     return np.hstack([cleft, cright])
 
PATCH
