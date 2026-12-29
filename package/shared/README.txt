QNAP Mellanox Diagnostics

This package provides Mellanox command-line utilities and a read-only query wrapper.

Run a firmware inventory query as administrator:

  /share/CACHEDEV1_DATA/.qpkg/QNAPMellTools/bin/mellanox-query 0a:00.0

The default PCI function is 0a:00.0. The wrapper only invokes the upstream "q" query operation.

The upstream mstflint executable also implements firmware write operations. The wrapper is a convenience interface, not a security boundary. Do not invoke firmware write commands during this diagnostic workflow.

The package has not been validated until installed and queried on the target TS-1685.
