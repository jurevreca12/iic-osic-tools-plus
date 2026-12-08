FROM hpretl/iic-osic-tools-devcontainer:2026.11
USER root
RUN apt update && \
    apt install -y --only-upgrade python3-pip && \
    apt install -y python3-dev \
                   boolector \
                   netcat-openbsd

RUN pip install  "cython<3.0.0" wheel && \
    pip install "PyYAML==5.2" --no-build-isolation && \ 
    pip install vcs_versioning pyelftools pexpect && \
    pip install git+https://github.com/jurevreca12/forastero.git@799ca81 \
                git+https://github.com/riscv-software-src/riscv-config@54171f2 \
                git+https://github.com/riscv-software-src/riscv-isac@777d2b4 \
                git+https://github.com/riscv-software-src/riscof@aa146d4 \
                git+https://github.com/jurevreca12/pyspike.git@7c92846 \
                git+https://github.com/jurevreca12/riscv-python-model@24daba0 && \
    pip install git+https://github.com/cocotb/cocotb.git@7cf5363 # installed separetly - version conflict
RUN pip install \
	pytest \
 	pytest-xdist \
	fpgacapzero \
	fastapi \
	uvicorn \
	jupyter \
	cocotb_kernel \
	pre-commit \
	rvgen


USER root
RUN curl -L https://github.com/sifive/elf2hex/archive/refs/tags/v20.08.00.00.tar.gz -o elf2hex.tar.gz && \
    tar -xvzpf elf2hex.tar.gz && \
    rm elf2hex.tar.gz && \
    cd elf2hex-* && \
    ./configure --target=riscv32-unknown-elf && \
    make && \
    make install && \
    cd .. && \
    rm -rf elf2hex-*

RUN git clone https://github.com/YosysHQ/riscv-formal && \
    cd riscv-formal && \
    git checkout 3a2512a22e79d5289f90a5ea2d208b21bba7b352 && \
    mkdir /foss/tools/riscv-formal && \
    cp -r ./checks /foss/tools/riscv-formal/ && \
    cp -r ./bus /foss/tools/riscv-formal/ && \
    cp -r ./insns /foss/tools/riscv-formal/ && \
    cp -r ./monitor /foss/tools/riscv-formal/ && \
    cd .. && \
    rm -rf riscv-formal && \
    sed -i "s/basedir\s=\sf\"{os\.getcwd()}\/\.\.\/\.\.\"/basedir = \"\/foss\/tools\/riscv-formal\"/" \
        /foss/tools/riscv-formal/checks/genchecks.py && \
    sed -i "s/corename\s=\sos\.getcwd()\.split(\"\/\")\[-1\]/corename = \"rvj1\"/" \
        /foss/tools/riscv-formal/checks/genchecks.py && \
    sed -i "s/with\sopen(f\"\.\.\/\.\./with open(f\"\/foss\/tools\/riscv-formal/" \
        /foss/tools/riscv-formal/checks/genchecks.py

RUN git clone https://github.com/riscv-collab/riscv-openocd && \
    cd riscv-openocd && \
    git checkout eb01c63 && \
    git submodule update --init ./jimtcl && \
    mkdir /foss/tools/riscv-openocd/ && \
    apt-get install -y libusb-1.0-0-dev && \
    ./bootstrap && \
    ./configure --prefix=/foss/tools/riscv-openocd/ --enable-ftdi --enable-internal-jimtcl && \
    make && \
    make install && \
    cd .. && \
    rm -rf riscv-openocd && \
    ln -s /foss/tools/riscv-openocd/bin/openocd /foss/tools/bin/openocd

#RUN apt update && \
#    wget http://security.ubuntu.com/ubuntu/pool/universe/n/ncurses/libtinfo5_6.3-2ubuntu0.2_amd64.deb && \
#    sudo apt install ./libtinfo5_6.3-2ubuntu0.2_amd64.deb && \
#    rm ./libtinfo5_6.3-2ubuntu0.2_amd64.deb

RUN cd /foss/tools && \
    git clone https://github.com/openXC7/prjxray.git && \
    cd prjxray && \
    git checkout 0.9.2 && \
    git submodule init && \
    git submodule update && \
    mkdir build && \
    cd build && \
    cmake .. && \
    make -j$(nproc) && \
    make install && \
    cd .. && \
    pip install -r requirements.txt && \
    sed -i "3i sys.path.append('/foss/tools/prjxray')" /usr/local/bin/fasm2frames

RUN cd /foss/tools && \
    git clone https://github.com/openXC7/prjxray-db && \
    cd prjxray-db && \
    git checkout a90f27c1

RUN apt -y update && apt install -y libboost-all-dev \
                   libantlr4-runtime-dev \
                   libeigen3-dev

RUN cd /foss/tools && \
    git clone https://github.com/openXC7/nextpnr-xilinx.git nextpnr-xilinx && \
    cd nextpnr-xilinx && \
    git checkout 0.9.8 && \
    git submodule init && \
    git submodule update && \
    mkdir build && \
    cd build && \
    cmake -DARCH=xilinx .. && \
    make -j$(nproc) && \
    make install

RUN cd /foss/tools/nextpnr-xilinx && \
    python xilinx/python/bbaexport.py --device xc7a100tcsg324-1 --bba xilinx/xc7a100t.bba && \
    ./build/bbasm -l xilinx/xc7a100t.bba xilinx/xc7a100t.bin && \
    rm xilinx/xc7a100t.bba

RUN cd /foss/tools/nextpnr-xilinx && \
    python xilinx/python/bbaexport.py --device xc7a50tcsg324-1 --bba xilinx/xc7a50t.bba && \
    ./build/bbasm -l xilinx/xc7a50t.bba xilinx/xc7a50t.bin && \
    rm xilinx/xc7a50t.bba

RUN cd /foss/tools/nextpnr-xilinx && \
    python xilinx/python/bbaexport.py --device xc7a35tcsg324-1 --bba xilinx/xc7a35t.bba && \
    ./build/bbasm -l xilinx/xc7a35t.bba xilinx/xc7a35t.bin && \
    rm xilinx/xc7a35t.bba

RUN cd /foss/tools/nextpnr-xilinx && \
    python xilinx/python/bbaexport.py --device xc7z010clg225-1 --bba xilinx/xc7z010.bba && \
    ./build/bbasm -l xilinx/xc7z010.bba xilinx/xc7z010.bin && \
    rm xilinx/xc7z010.bba

RUN cd /foss/tools/nextpnr-xilinx && \
    python xilinx/python/bbaexport.py --device xc7z020clg484-1 --bba xilinx/xc7z020.bba && \
    ./build/bbasm -l xilinx/xc7z020.bba xilinx/xc7z020.bin && \
    rm xilinx/xc7z020.bba

RUN apt -y install g++ unzip zip

RUN wget https://github.com/bazelbuild/bazelisk/releases/download/v1.29.0/bazelisk-amd64.deb && \
    apt install ./bazelisk-amd64.deb && \
    rm ./bazelisk-amd64.deb

RUN cd /foss/tools && \
    git clone https://github.com/lromor/fpga-assembler.git fpga-assembler && \
    cd fpga-assembler && \
    bazel build -c opt //fpga:fpga-as && install -D --strip bazel-bin/fpga/fpga-as /foss/tools/bin/fpga-as

RUN sudo apt -y install openfpgaloader liblz4-dev

# replace verilator with latest main for UVM support
RUN cd /foss/tools && \
    rm -rf verilator && \
    git clone --filter=blob:none --no-checkout https://github.com/verilator/verilator verilator_src && \
    cd verilator_src && \
    git checkout 822dc1e && \
    autoconf && \
    ./configure --prefix=/foss/tools/verilator && \
    make -j `nproc` && \
    make install && \
    find "/foss/tools/verilator" -type f -executable -exec strip {} \;

USER designer
