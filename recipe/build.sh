#!/bin/bash

# Run GLIBC check
check-glibc bin/* lib/*.so.* lib64/*.so.*

# Stubs, pkg-config files, and Fortran bindings come from the CUDA Toolkit archive in ctk/
if [[ -d ctk ]]; then
    mv ctk/lib/stubs lib/
    mv ctk/pkg-config .
    [[ -d ctk/src ]] && mv ctk/src .
    rm -rf ctk
fi

# Install to conda style directories
[[ -d lib64 ]] && mv lib64 lib
mkdir -p ${PREFIX}/lib
if [[ -d pkg-config ]]; then
    mkdir -p ${PREFIX}/lib/pkgconfig
    mv pkg-config/* ${PREFIX}/lib/pkgconfig/
    rmdir pkg-config
    sed -E -i "s|cudaroot=.+|cudaroot=$PREFIX|g" $PREFIX/lib/pkgconfig/cublas*.pc
fi

[[ ${target_platform} == "linux-64" ]] && targetsDir="targets/x86_64-linux"
[[ ${target_platform} == "linux-ppc64le" ]] && targetsDir="targets/ppc64le-linux"
[[ ${target_platform} == "linux-aarch64" ]] && targetsDir="targets/sbsa-linux"

for i in `ls`; do
    [[ $i == "build_env_setup.sh" ]] && continue
    [[ $i == "conda_build.sh" ]] && continue
    [[ $i == "metadata_conda_debug.yaml" ]] && continue
    if [[ $i == "lib" ]] || [[ $i == "include" ]]; then
        # Headers and libraries are installed to targetsDir
        mkdir -p ${PREFIX}/${targetsDir}
        mkdir -p ${PREFIX}/$i
        cp -rv $i ${PREFIX}/${targetsDir}
        if [[ $i == "lib" ]]; then
            for j in "$i"/*.so*; do
                # Shared libraries are symlinked in $PREFIX/lib
                ln -s ${PREFIX}/${targetsDir}/$j ${PREFIX}/$j

                if [[ $j =~ \.so\. ]]; then
                    patchelf --set-rpath '$ORIGIN' --force-rpath ${PREFIX}/${targetsDir}/$j
                fi
            done
        fi
    else
        # Put all other files in targetsDir
        mkdir -p ${PREFIX}/${targetsDir}/${component_name}
        cp -rv $i ${PREFIX}/${targetsDir}/${component_name}
    fi
done
