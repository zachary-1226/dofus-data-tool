# --- 第一阶段：构建环境 ---
# 使用官方 Go 轻量级镜像作为构建基础
FROM golang:1.25-alpine AS builder

# 设置工作目录
WORKDIR /app

# 安装必要的系统构建工具（如 git）
# 因为项目可能包含从 Git 下载的依赖，或者测试环境需要 git 历史
RUN apk add --no-cache git

# 将当前目录下的所有文件拷贝到容器中
# 包含 .git 文件夹，以满足测试环境对 Git 历史的需求
COPY . .

# 下载 Go 依赖包
RUN go mod download

# 编译项目
# -o 指定输出文件名，这里编译为 dofus-data-tool
# CGO_ENABLED=0 确保生成的是静态链接二进制文件
RUN CGO_ENABLED=0 GOOS=linux go build -o dofus-data-tool .

# --- 第二阶段：运行环境 ---
# 使用极小的 alpine 镜像作为最终运行环境
FROM alpine:latest

# 设置工作目录
WORKDIR /app

# 安装必要的运行时依赖
# 1. ca-certificates: 用于 HTTPS 请求
# 2. docker-cli: 因为该工具会调用 docker pull/run 运行解包子容器
# 3. tzdata: 处理时区相关逻辑
RUN apk add --no-cache ca-certificates docker-cli tzdata

# 从构建阶段拷贝编译好的二进制文件
COPY --from=builder /app/dofus-data-tool .

# 拷贝必要的静态资源或数据文件夹
COPY --from=builder /app/persistent ./persistent

# 设置容器启动时的默认命令
ENTRYPOINT ["./dofus-data-tool"]
CMD ["version"]
