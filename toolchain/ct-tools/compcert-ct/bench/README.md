This directory contains the tools we used to perform the experimental
measurements on the programs of our benchmark. The sub-directory `test` 
contains the sources of these programs.


In order to reproduce our experiments,

1. Compile our modified version of CompCert in the parent directory.

2. Download the version 3.4 of CompCert and extract the content of the archive
   in the current directory (compcert-ct-preserv/bench/):

      `wget http://compcert.inria.fr/release/compcert-3.4.tgz`

      `tar -xvzf compcert-3.4.tgz`

   then compile CompCert 3.4.

3. Compile the programs of the benchmark with:

      `make`

   It will compile all the programs with our modified CompCert, CompCert 3.4,
   gcc -O0, gcc -O1, gcc -O2 and gcc -O3.

4. If needed, install python3, with the following python modules:
      numpy
      scipy
      matplotlib

5. Run the `bench.py` script with:

      `python3 -i bench.py`

   You will need to have python3 and all the required modules installed.
   We provide the data we have measured during our experiments (in the file
   `bench.data`), and you may load it using:

      `>>> data = load_data("bench.data")`

   We used gcc 8.1.1 for our measurements.
   You may run your own measurements as well with:

      `>>> data = run_bench(n)`

   with `n` the number of iterations. On our configuration, one iteration runs
   in about 4 minutes.

   Finally, you may plot the data with:

      `>>> plot_bench(data)`
