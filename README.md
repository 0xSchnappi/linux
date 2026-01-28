## 第一部分：创建根文件系统

我创建的根文件系统是 ubuntu24.04 x86-64的

1. 安装需要的工具和库
   ```shell
   sudo apt update
   sudo apt install qemu-user-static debootstrap qemu-system-x86_64 binfmt-support
   ```
2. 创建文件夹并下载文件系统包
   ```shell
   mkdir ~/rootfs_ubuntu2404_x86_64 && cd ~/
   debootstrap --arch=amd64 --foreign noble ./rootfs_ubuntu2404_x86_64/ http://archive.ubuntu.com/ubuntu/
   # 复制用于模拟命令，因为是在arm64 ubuntu上构建的
   cp /usr/bin/qemu-x86_64-static ~/rootfs_ubuntu2404_x86_64/usr/bin/
   ```

## 第二部分：配置系统

1. 进入系统配置
   `chroot ./ubuntu-rootfs`
2. 配置文件系统
   `/debootstrap/debootstrap --second-stage`
3. 配置 root 用户密码和计算机名称
   ```shell
   passwd root
   echo "ubuntu2404-amd64" > /etc/hostname
   ```

## 第三部分：打包

```shell
# 先将目录压缩
tar -cvJf rootfs_ubuntu2404_x86_64.tar.xz rootfs_ubuntu2404_x86_64/
# 再将目录拆分成包，方便 github 上传
split -d -b 80m rootfs_ubuntu2404_x86_64.tar.xz -- rootfs_ubuntu2404_x86_64.part
```

## 第四部分：安装内核和启动

```shell
# 编译内核
./run_ubuntu2404_x86-64.sh build_kernel
# 安装内核，并构建镜像文件
./run_ubuntu2404_x86-64.sh build_rootfs
# 启动系统
./run_ubuntu2404_x86-64.sh run
```
