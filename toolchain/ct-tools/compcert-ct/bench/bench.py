import subprocess
import sys
from math import *
from time import *
import pickle
import numpy as np
import scipy.stats
import matplotlib.pyplot as plt
import matplotlib.ticker as ticker
import random

COMPILERS = ["gcc-O0", "CompCert-3.4", "CompCert-CT", "gcc-O1", "gcc-O2", "gcc-O3"]
PROGRAMS = [
#   (<program name>, <number of execution per iteration>)
    ("curve25519-donna", 50000),
    ("tea", 500000),
    ("bear_des_ct", 5000000),
    ("bear_sha1", 5000000),
    ("bear_sha256", 5000000),
    ("salsa20", 50000),
    ("snow-2.0", 5000000),
    ("mbedtls_sha1", 50000000),
    ("mbedtls_sha256", 5000000),
    ("mbedtls_sha512", 5000000),
    ("nacl_chacha20", 50000000),
    ("nacl_sha256", 5000000),
    ("nacl_sha512", 5000000)
]

data = {}

def randomly(seq):
    shuffled = list(seq)
    random.shuffle(shuffled)
    return iter(shuffled)

# Runs <nb_iter> executions of every <programs> compiled with every <compilers>.
# Appends the results in the <data> object, and returns it.
def run_bench(nb_iter = 1, data = {}, compilers = COMPILERS, programs = PROGRAMS):
    for i in range(nb_iter):
        print("\nIteration {}/{}\n".format(i+1, nb_iter))
        for (p, n) in randomly(programs):
            print("Program: ", p)
            for c in randomly(compilers):
                if c not in data:
                    data[c] = {}
                if p not in data[c]:
                    data[c][p] = []
                instr = "/usr/bin/time -f '%e' out/" + c + "/" + p + " " + str(n)
                print("  " + c + "... ", end="")
                sys.stdout.flush()
                t = float(subprocess.check_output(instr, shell=True, stderr=subprocess.STDOUT))
                print(t, end="s\n")
                data[c][p] += [t]
            print()
    return data


# Normalizes the <data>, using the compiler <ref_compiler> as a reference
def normalize_data(data, ref_compiler):
    data_n = {}
    for c in COMPILERS:
        #if c != ref_compiler:
        data_n[c] = {}
        for (p, _) in PROGRAMS:
            data_n[c][p] = []
            for i in range(len(data[c][p])):
                data_n[c][p] += [data[c][p][i] / data[ref_compiler][p][i]]
    return data_n


def save_data(data, filename):
    pickle.dump(data, open(filename, "wb"))

def load_data(filename):
    return pickle.load(open(filename, "rb"))


# From https://stackoverflow.com/questions/15033511/compute-a-confidence-interval-from-sample-data
def confidence_interval(data, confidence=0.95):
    a = 1.0 * np.array(data)
    n = len(a)
    se = scipy.stats.sem(a)
    h = se * scipy.stats.t.ppf((1 + confidence) / 2., n-1)
    return h


def plot_bench(data):

    ref_compiler = "gcc-O0"
    # Normalize all the data using CompCert 3.4 as a reference
    data_norm = normalize_data(data, ref_compiler)

    # Clear the plot
    plt.clf()

    # Set font and font size
    plt.rcParams["font.family"] = "Linux Libertine O"
    plt.rcParams["font.size"] = 24

    # Compute the width of a bar
    barWidth = 1 / (len(COMPILERS)+2)

    colors = [("#b3de69", "#96ba58"), ("#fdb462", "#d49752"), ("#80b1d3", "#6b94b1"), ("#ffed6f", "#d5c65d"), ("#ac32f5", "#7c20e1"), ("#ff9999", "#dd7777")]
    labels = ["GCC -O0", "CompCert 3.4", "CompCert-CT", "GCC -O1", "GCC -O2", "GCC -O3"]

    COMPILERS2 = []
    for c in COMPILERS:
        if c != ref_compiler:
            COMPILERS2 += [c]

    # Plot all the bars
    for i, c in enumerate(COMPILERS):
        r = [x + barWidth * (i-1.5) for x in range(len(data_norm[c]))]
        mean = [np.mean(data_norm[c][p]) for (p, _) in PROGRAMS]
        err = [confidence_interval(data_norm[c][p], 0.99) for (p, _) in PROGRAMS]
        plt.bar(r, mean, yerr=err, ecolor="black", capsize=5, width=barWidth, color=colors[i][0], edgecolor=colors[i][1], label=labels[i])

    # Red line at y=1
    # plt.axhline(y=0, color="r", linestyle="-")


    # Add label and ticks on x axis
    plt.xlabel("Programs", fontweight="bold")
    plt.xticks([r + barWidth for r in range(len(PROGRAMS))], [p for (p, _) in PROGRAMS], rotation=70)

    # Add label on y axis
    plt.ylabel("Relative execution speed, using\n " + ref_compiler + " as a reference")
    plt.ylim(bottom=0, top=1.125)

    # Add grid
    ax = plt.gca()
    ax.set_axisbelow(True)
    ax.yaxis.grid(True, linestyle="dashed")
    ax.yaxis.set_major_formatter(ticker.FuncFormatter(lambda y, _: "{:g}%".format(y*100)))
    # Create legend
    plt.legend(loc='upper center', bbox_to_anchor=(0.5, 1.0), shadow=True, ncol=6)

    # Show
    plt.show()

data = load_data("bench.data")
