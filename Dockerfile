# 使用 Ubuntu 24.04 作为基础镜像
FROM ubuntu:24.04

# 设置环境变量以避免交互式提示
ENV DEBIAN_FRONTEND=noninteractive

# 备份原始源文件，并使用清华大学镜像源
RUN mv /etc/apt/sources.list /etc/apt/sources.list.bak && \
    echo "Types: deb\n\
URIs: http://mirrors.tuna.tsinghua.edu.cn/ubuntu-ports\n\
Suites: noble noble-updates noble-backports\n\
Components: main restricted universe multiverse\n\
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n\n\
Types: deb\n\
URIs: http://ports.ubuntu.com/ubuntu-ports\n\
Suites: noble-security\n\
Components: main restricted universe multiverse\n\
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg" > /etc/apt/sources.list.d/ubuntu.sources



# 更新包管理器并安装编译 Linux 内核所需的依赖
RUN apt-get update && apt-get install -y \
    build-essential \
    bison \
    flex \
    libelf-dev \
    libncurses5-dev \
    libssl-dev \
    openssl \
    gcc-x86-64-linux-gnu \
    zstd \
    bc \
    rsync \
    cpio \
    debootstrap \
    qemu-user-static \
    binfmt-support \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# 创建工作目录
WORKDIR /linux

# 默认命令
CMD ["/bin/bash"]
