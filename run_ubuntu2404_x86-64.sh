#!/bin/bash

LROOT=$PWD
JOBCOUNT=${JOBCOUNT=$(nproc)}
export ARCH=x86
export CROSS_COMPILE=x86_64-linux-gnu-
export INSTALL_PATH=$LROOT/rootfs_ubuntu2404_x86_64/boot/
export INSTALL_MOD_PATH=$LROOT/rootfs_ubuntu2404_x86_64/
export INSTALL_HDR_PATH=$LROOT/rootfs_ubuntu2404_x86_64/usr/

kernel_build=$PWD/rootfs_ubuntu2404_x86_64/usr/src/linux/
rootfs_path=$PWD/rootfs_ubuntu2404_x86_64
rootfs_image=$PWD/rootfs_ubuntu2404_x86_64.ext4

rootfs_size=4096
SMP="-smp 4"

QEMU=/Volumes/AaBbCcDd/release/qemu-10.2.0/build/qemu-system-x86_64-unsigned

rootfs_arg="root=/dev/vda rootfstype=ext4 rw"
kernel_arg="noinitrd nokaslr"
crash_arg="crashkernel=256M"
dyn_arg="vfio.dyndbg=+pflmt irq_gic_v3_its.dyndbg=+pflmt iommu.dyndbg=+pflmt irqdomain.dyndbg=+pflmt"
debug_arg="loglevel=8 sched_debug"

if [ $# -lt 1 ]; then
	echo "Usage: $0 [arg]"
	echo "menuconfig: reconfig the kernel"
	echo "build_kernel: build the kernel image."
	echo "build_rootfs: build the rootfs image, need root privilege"
	echo "update_rootfs: update kernel modules for rootfs image, need root privilege."
	echo "run: run debian system."
	echo "run debug: enable gdb debug server."
fi

if [ $# -eq 2 ] && [ $2 == "debug" ]; then
	echo "Enable qemu debug server"
	DBG="-s -S"
	SMP=""
fi

make_kernel_image(){
		echo "start build kernel image..."92
		
		make ubuntu2404_defconfig
		make -j $JOBCOUNT
}

make_menuconfig(){
               echo "start re-config kernel"
               make ubuntu2404_defconfig
               make menuconfig
               cp .config $PWD/arch/x86/configs/ubuntu2404_defconfig
}

prepare_rootfs(){
		if [ ! -d $rootfs_path ]; then
			echo "decompressing rootfs..."
			# split -d -b 80m rootfs_ubuntu2404_x86_64.tar.xz -- rootfs_ubuntu2404_x86_64.part 
			cat rootfs_ubuntu2404_x86_64.part0* > rootfs_ubuntu2404_x86_64.tar.xz
			tar -Jxf rootfs_ubuntu2404_x86_64.tar.xz
		fi
}

build_kernel_devel(){
	kernver="$(cat include/config/kernel.release)"
	echo "kernel version: $kernver"

	mkdir -p $kernel_build
	rm rootfs_ubuntu2404_x86_64/lib/modules/$kernver/build
	cp -a include $kernel_build
	cp Makefile .config Module.symvers System.map vmlinux $kernel_build
	mkdir -p $kernel_build/arch/x86/
	mkdir -p $kernel_build/arch/x86/kernel/

	cp -a arch/x86/include $kernel_build/arch/x86/
	cp -a arch/x86/Makefile $kernel_build/arch/x86/
	cp arch/x86/kernel/module.lds $kernel_build/arch/x86/kernel/

	ln -s /usr/src/linux rootfs_ubuntu2404_x86_64/lib/modules/$kernver/build

	# ln to debian linux-5.0/scripts
	ln -s /usr/src/linux-kbuild/scripts rootfs_ubuntu2404_x86_64/usr/src/linux/scripts
	#ln -s /usr/src/linux-kbuild/tools rootfs_ubuntu2404_x86_64/usr/src/linux/tools
}

check_root(){
		if [ "$(id -u)" != "0" ];then
			echo "superuser privileges are required to run"
			echo "sudo ./run_ubuntu2404_x86_64.sh build_rootfs"
			exit 1
		fi
}

update_rootfs(){
		if [ ! -f $rootfs_image ]; then
			echo "rootfs image is not present..., pls run build_rootfs"
		else
			echo "update rootfs ..."

			mkdir -p $rootfs_path
			echo "mount ext4 image into rootfs_ubuntu2404_x86_64"
			mount -t ext4 $rootfs_image $rootfs_path -o loop

			make install
			make modules_install -j $JOBCOUNT
			#make headers_install

			build_kernel_devel

			umount $rootfs_path
			chmod 777 $rootfs_image

			rm -rf $rootfs_path
		fi

}

build_rootfs(){
		if [ ! -f $rootfs_image ]; then
			make install
			make modules_install -j $JOBCOUNT
			# make headers_install

			build_kernel_devel

			echo "making image..."
			dd if=/dev/zero of=$rootfs_image bs=1M count=$rootfs_size
			mkfs.ext4 $rootfs_image
			mkdir -p tmpfs
			echo "copy data into rootfs..."
			mount -t ext4 $rootfs_image tmpfs/ -o loop
			cp -af $rootfs_path/* tmpfs/
			umount tmpfs
			chmod 777 $rootfs_image

			rm -rf $rootfs_path
		fi

}

run_qemu_ubuntu2404_x86_64(){
		# cmd="$QEMU -m 1024 -cpu max,sve=on,sve256=on -M virt,gic-version=3,its=on,iommu=smmuv3\
		# 	-nographic $SMP -kernel arch/x86/boot/bzImage \
		# 	-append \"$kernel_arg $debug_arg $rootfs_arg $crash_arg $dyn_arg\"\
		# 	-drive if=none,file=$rootfs_image,id=hd0\
		# 	-device virtio-blk-device,drive=hd0\
		# 	--fsdev local,id=kmod_dev,path=./kmodules,security_model=none\
		# 	-device virtio-9p-pci,fsdev=kmod_dev,mount_tag=kmod_mount\
		# 	$DBG"
		cmd="$QEMU -M pc -cpu qemu64 -m 1G -smp 2 \
			-kernel arch/x86_64/boot/bzImage \
			-append \"root=/dev/vda rw console=ttyS0\" \
			-drive if=none,file=rootfs_ubuntu2404_x86_64.ext4,id=hd0,format=raw \
			-device virtio-blk-pci,drive=hd0 \
			-nographic"
		echo "running:"
		echo $cmd
		eval $cmd

}

case $1 in
	build_kernel)
		make_kernel_image
		#prepare_rootfs
		#build_rootfs
		;;
	
	menuconfig)
		make_menuconfig
		;;

	build_rootfs)
		#make_kernel_image
		check_root
		prepare_rootfs
		build_rootfs
		;;

	update_rootfs)
		update_rootfs
		;;
	run)

		if [ ! -f $LROOT/arch/x86/boot/bzImage ]; then
			echo "canot find kernel image, pls run build_kernel command firstly!!"
			exit 1
		fi

		if [ ! -f $rootfs_image ]; then
			echo "canot find rootfs image, pls run build_rootfs command firstly!!"
			exit 1
		fi

		#prepare_rootfs
		#build_rootfs
		run_qemu_ubuntu2404_x86_64
		;;
esac

