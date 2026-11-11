final: prev: {
  # 直接拉取 Google Cloud Storage / 官方发布的预编译二进制（由 nvfetcher 管理）
  kubectl = final.kubectl-bin;
  minikube = final.minikube-bin;
  kind = final.kind-bin;
}
