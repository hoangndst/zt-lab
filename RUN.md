# Start the lab

## Setup
### 1. Create the namespace

```bash
$ make namespace
./script/namespace.sh
Applying namespace manifest: manifests/00-namespace.yaml
namespace/zt-lab created
Namespace status: zt-lab
NAME     STATUS   AGE
zt-lab   Active   1s
```

### 2. Create the service accounts

```bash
$ make service-accounts 
./script/sa.sh
Applying service account manifest: manifests/01-service-accounts.yaml
serviceaccount/backend-sa created
serviceaccount/attacker-sa created
serviceaccount/sensitive-api-sa created
Verifying service account: backend-sa
Verifying service account: attacker-sa
Verifying service account: sensitive-api-sa
Service accounts are present in namespace: zt-lab
NAME               AGE
attacker-sa        3s
backend-sa         4s
default            34s
sensitive-api-sa   3s
```

### 3. Deploy the applications

```bash
$ make applications 
./script/app.sh
Applying application manifest: manifests/02-apps.yaml
deployment.apps/backend created
deployment.apps/attacker created
deployment.apps/sensitive-api created
service/sensitive-api created
Waiting for deployment rollout: backend
deployment "backend" successfully rolled out
Waiting for deployment rollout: attacker
deployment "attacker" successfully rolled out
Waiting for deployment rollout: sensitive-api
deployment "sensitive-api" successfully rolled out
Deployments ready in namespace: zt-lab
NAME            READY   UP-TO-DATE   AVAILABLE   AGE
attacker        1/1     1            1           3s
backend         1/1     1            1           4s
sensitive-api   1/1     1            1           3s
```

![Applications deployed](./assets/overview-app.png)

## Connectivity Tests under baseline policy
### 1. Run the baseline

```bash
$ make baseline
./script/run-baseline.sh
Backend pod: backend-6dd8db58df-s9d7t
Attacker pod: attacker-58878bd464-mflch
Sensitive API pod: sensitive-api-677bfb59f7-nk2hd
Testing baseline backend-sa -> http://sensitive-api/get
* Host sensitive-api:80 was resolved.
* IPv6: (none)
* IPv4: 10.96.38.177
*   Trying 10.96.38.177:80...
* Connected to sensitive-api (10.96.38.177) port 80
* using HTTP/1.x
> GET /get HTTP/1.1
> Host: sensitive-api
> User-Agent: curl/8.10.1
> Accept: */*
> 
* Request completely sent off
< HTTP/1.1 200 OK
< Access-Control-Allow-Credentials: true
< Access-Control-Allow-Origin: *
< Content-Type: application/json; charset=utf-8
< Date: Sat, 02 May 2026 18:11:05 GMT
< Content-Length: 245
< 
{ [245 bytes data]
* Connection #0 to host sensitive-api left intact
{
  "args": {},
  "headers": {
    "Accept": [
      "*/*"
    ],
    "Host": [
      "sensitive-api"
    ],
    "User-Agent": [
      "curl/8.10.1"
    ]
  },
  "method": "GET",
  "origin": "10.244.3.105",
  "url": "http://sensitive-api/get"
}

Testing baseline attacker -> http://sensitive-api/get
* Host sensitive-api:80 was resolved.
* IPv6: (none)
* IPv4: 10.96.38.177
*   Trying 10.96.38.177:80...
* Connected to sensitive-api (10.96.38.177) port 80
* using HTTP/1.x
> GET /get HTTP/1.1
> Host: sensitive-api
> User-Agent: curl/8.10.1
> Accept: */*
> 
* Request completely sent off
< HTTP/1.1 200 OK
< Access-Control-Allow-Credentials: true
< Access-Control-Allow-Origin: *
< Content-Type: application/json; charset=utf-8
< Date: Sat, 02 May 2026 18:11:07 GMT
< Content-Length: 244
< 
{ [244 bytes data]
* Connection #0 to host sensitive-api left intact
{
  "args": {},
  "headers": {
    "Accept": [
      "*/*"
    ],
    "Host": [
      "sensitive-api"
    ],
    "User-Agent": [
      "curl/8.10.1"
    ]
  },
  "method": "GET",
  "origin": "10.244.3.86",
  "url": "http://sensitive-api/get"
}
```

### 2. Review the analytics

- **What should be allowed/blocked**
  - `backend-sa -> /get`: allowed (`HTTP/1.1 200 OK`).
  - `attacker-sa -> /get`: also allowed (`HTTP/1.1 200 OK`).
- **Why both are allowed**
  - At baseline, there is no Cilium policy selecting `sensitive-api`, so traffic is not restricted by service account, path, or method yet.
  - Service traffic goes through `Service:80` and is forwarded to container `targetPort:8080`.
- **How to read output quickly**
  - `Connected to sensitive-api ... port 80` + `HTTP/1.1 200 OK` means request reached app and app returned success.
  - If both source pods show 200, baseline state is correct before applying zero-trust rules.

## Connectivity Tests under L4 policy
### 1. Apply the L4 policy

```bash
$ make l4-policy 
./script/l4-policy.sh
Resetting existing CiliumNetworkPolicies in zt-lab
No resources found
Applying L4 policy manifest: manifests/10-l4-serviceaccount-policy.yaml
ciliumnetworkpolicy.cilium.io/allow-backend-sa-l4-only created
Waiting for policy to be visible: allow-backend-sa-l4-only
ciliumnetworkpolicy.cilium.io/allow-backend-sa-l4-only condition met
Active CiliumNetworkPolicies in zt-lab:
NAME                       AGE   VALID
allow-backend-sa-l4-only   2s    True
Policy details: allow-backend-sa-l4-only
Name:         allow-backend-sa-l4-only
Namespace:    zt-lab
Labels:       <none>
Annotations:  <none>
API Version:  cilium.io/v2
Kind:         CiliumNetworkPolicy
Metadata:
  Creation Timestamp:  2026-05-02T18:14:23Z
  Generation:          1
  Resource Version:    162508
  UID:                 42411616-c2d3-4b7c-ba76-66f40d774591
Spec:
  Endpoint Selector:
    Match Labels:
      App:  sensitive-api
  Ingress:
    From Endpoints:
      Match Labels:
        io.cilium.k8s.policy.serviceaccount:  backend-sa
    To Ports:
      Ports:
        Port:      8080
        Protocol:  TCP
Status:
  Conditions:
    Last Transition Time:  2026-05-02T18:14:23Z
    Message:               Policy validation succeeded
    Status:                True
    Type:                  Valid
Events:                    <none>
```

### 2. Run the L4 policy

```bash
$ make run-l4
./script/run-l4-policy.sh
Backend pod: backend-6dd8db58df-s9d7t
Attacker pod: attacker-58878bd464-mflch
Testing L4 policy backend-sa -> http://sensitive-api/get
* Host sensitive-api:80 was resolved.
* IPv6: (none)
* IPv4: 10.96.38.177
*   Trying 10.96.38.177:80...
* Connected to sensitive-api (10.96.38.177) port 80
* using HTTP/1.x
> GET /get HTTP/1.1
> Host: sensitive-api
> User-Agent: curl/8.10.1
> Accept: */*
> 
* Request completely sent off
< HTTP/1.1 200 OK
< Access-Control-Allow-Credentials: true
< Access-Control-Allow-Origin: *
< Content-Type: application/json; charset=utf-8
< Date: Sat, 02 May 2026 18:17:04 GMT
< Content-Length: 245
< 
{ [245 bytes data]
* Connection #0 to host sensitive-api left intact
{
  "args": {},
  "headers": {
    "Accept": [
      "*/*"
    ],
    "Host": [
      "sensitive-api"
    ],
    "User-Agent": [
      "curl/8.10.1"
    ]
  },
  "method": "GET",
  "origin": "10.244.3.105",
  "url": "http://sensitive-api/get"
}

Testing L4 policy attacker -> http://sensitive-api/get
* Host sensitive-api:80 was resolved.
* IPv6: (none)
* IPv4: 10.96.38.177
*   Trying 10.96.38.177:80...

* ipv4 connect timeout after 5000ms, move on!
* Failed to connect to sensitive-api port 80 after 5002 ms: Timeout was reached
* closing connection #0
command terminated with exit code 28
Request from attacker was denied as expected.
```

![L4 policy connectivity test results](./assets/l4-hubble.png)

### 3. Review the analytics

- **Policy behavior at L4**
  - Policy `allow-backend-sa-l4-only` allows ingress to `sensitive-api` only from `serviceaccount=backend-sa`.
  - Allowed destination is only `TCP/8080` on selected workload (`app: sensitive-api`).
  - At service level we call `http://sensitive-api` on port 80, but service forwards to pod port 8080, so this still matches policy.
- **What should be allowed/blocked**
  - `backend-sa -> /get`: allowed (typically `200 OK`).
  - `attacker-sa -> /get`: blocked before HTTP layer (timeout, connect fail, curl non-zero like exit 28).
- **Why attacker often shows timeout instead of 403**
  - L4 policy enforces network/port admission first; blocked traffic may never reach the HTTP server.
  - Because request is dropped before app response, curl sees connection failure (`000`/timeout) instead of HTTP status code.

## Connectivity Tests under L7 policy
### 1. Apply the L7 policy

```bash
]$ make l7-policy 
./script/l7-policy.sh
Resetting existing CiliumNetworkPolicies in zt-lab
ciliumnetworkpolicy.cilium.io "allow-backend-sa-l4-only" deleted from zt-lab namespace
Applying L7 policy manifest: manifests/20-l7-serviceaccount-policy.yaml
ciliumnetworkpolicy.cilium.io/allow-backend-sa-l7-only created
Waiting for policy to be visible: allow-backend-sa-l7-only
ciliumnetworkpolicy.cilium.io/allow-backend-sa-l7-only condition met
Active CiliumNetworkPolicies in zt-lab:
NAME                       AGE   VALID
allow-backend-sa-l7-only   1s    True
Policy details: allow-backend-sa-l7-only
Name:         allow-backend-sa-l7-only
Namespace:    zt-lab
Labels:       <none>
Annotations:  <none>
API Version:  cilium.io/v2
Kind:         CiliumNetworkPolicy
Metadata:
  Creation Timestamp:  2026-05-02T18:22:06Z
  Generation:          1
  Resource Version:    163467
  UID:                 b3f7c6d4-8b1c-4ff3-adba-451c2b4d1f8e
Spec:
  Endpoint Selector:
    Match Labels:
      App:  sensitive-api
  Ingress:
    From Endpoints:
      Match Labels:
        io.cilium.k8s.policy.serviceaccount:  backend-sa
    To Ports:
      Ports:
        Port:      8080
        Protocol:  TCP
      Rules:
        Http:
          Method:  GET
          Path:    /get
Status:
  Conditions:
    Last Transition Time:  2026-05-02T18:22:06Z
    Message:               Policy validation succeeded
    Status:                True
    Type:                  Valid
Events:                    <none>
```

### 2. Run the L7 policy

```bash
$ make run-l7 
./script/run-l7-policy.sh
Backend pod: backend-6dd8db58df-s9d7t
Attacker pod: attacker-58878bd464-mflch
=== L7 tests for /get ===
Testing L7 policy backend-sa GET /get -> http://sensitive-api/get
* Host sensitive-api:80 was resolved.
* IPv6: (none)
* IPv4: 10.96.38.177
*   Trying 10.96.38.177:80...
* Connected to sensitive-api (10.96.38.177) port 80
* using HTTP/1.x
> GET /get HTTP/1.1
> Host: sensitive-api
> User-Agent: curl/8.10.1
> Accept: */*
> 
* Request completely sent off
{
  "args": {},
  "headers": {
    "Accept": [
      "*/*"
    ],
    "Host": [
      "sensitive-api"
    ],
    "User-Agent": [
      "curl/8.10.1"
    ],
    "X-Envoy-Expected-Rq-Timeout-Ms": [
      "3600000"
    ],
    "X-Envoy-Internal": [
      "true"
    ],
    "X-Forwarded-Proto": [
      "http"
    ],
    "X-Request-Id": [
      "79a5b924-08db-4f13-a62e-7384236786c4"
    ]
  },
  "method": "GET",
  "origin": "10.244.3.116",
  "url": "http://sensitive-api/get"
}
< HTTP/1.1 200 OK
< access-control-allow-credentials: true
< access-control-allow-origin: *
< content-type: application/json; charset=utf-8
< date: Sat, 02 May 2026 18:30:42 GMT
< content-length: 475
< x-envoy-upstream-service-time: 0
< server: envoy
< 
{ [475 bytes data]
* Connection #0 to host sensitive-api left intact

Testing L7 policy attacker-sa GET /get -> http://sensitive-api/get
* Host sensitive-api:80 was resolved.
* IPv6: (none)
* IPv4: 10.96.38.177
*   Trying 10.96.38.177:80...

* ipv4 connect timeout after 5000ms, move on!
* Failed to connect to sensitive-api port 80 after 5002 ms: Timeout was reached
* closing connection #0
command terminated with exit code 28
Request from attacker-sa GET /get was denied as expected.

=== L7 tests for /anything/admin ===
Running L7 HTTP code test: l7 backend-sa GET /anything/admin
l7 backend-sa GET /anything/admin: 403
Running L7 HTTP code test: l7 attacker-sa GET /anything/admin
l7 attacker-sa GET /anything/admin: 000
command terminated with exit code 28
```

![L7 policy connectivity test results](./assets/l7-hubble.png)

### 3. Review the analytics

- **Policy behavior at L7**
  - Policy `allow-backend-sa-l7-only` keeps L4 constraints (`from backend-sa`, `to TCP/8080`) and adds HTTP rules:
    - method must be `GET`
    - path must match `/get`
  - This means caller identity, protocol/port, and HTTP semantics must all match.
- **What should be allowed/blocked**
  - `backend-sa GET /get`: allowed (`200 OK`).
  - `backend-sa GET /anything/admin`: denied by L7 rule (typically `403`).
  - `attacker-sa` requests: denied because it already fails source identity check (even before path check).
- **Why we may see `403` in one case and `000`/timeout in another**
  - `403` appears when request reaches HTTP enforcement point and is explicitly rejected by L7 policy.
  - `000`/timeout appears when flow is blocked earlier at L3/L4 identity/port gate, so no HTTP response is produced.

## Fortio Analytics Benchmarks with Service Accounts backend-sa

```bash
$ $ make fortio
./script/run-fortio-analytics.sh
Running Fortio benchmark for an allowed endpoint request
All commands and output from this session will be recorded in container logs, including credentials and sensitive information passed through the command prompt.
If you don't see a command prompt, try pressing enter.
{"ts":1777747660.153418,"level":"info","r":57,"file":"periodic.go","line":882,"msg":"T000 ended after 10.003214782s : 25 calls. qps=2.4991965627875485"}
{"ts":1777747660.154350,"level":"info","r":60,"file":"periodic.go","line":882,"msg":"T003 ended after 10.004119083s : 25 calls. qps=2.498970653246471"}
{"ts":1777747660.154741,"level":"info","r":58,"file":"periodic.go","line":882,"msg":"T001 ended after 10.004563996s : 25 calls. qps=2.498859521513925"}
{"ts":1777747660.155049,"level":"info","r":59,"file":"periodic.go","line":882,"msg":"T002 ended after 10.004874438s : 25 calls. qps=2.498781984214243"}
Ended after 10.004972894s : 100 calls. qps=9.995
{"ts":1777747660.155247,"level":"info","r":1,"file":"periodic.go","line":598,"msg":"Run ended","run":0,"elapsed":10004972894,"calls":100,"qps":9.995029577738304}
Sleep times : count 96 avg 0.41286707 +/- 0.0008515 min 0.411151411 max 0.415265596 sum 39.6352389
Aggregated Function Time : count 100 avg 0.0031979707 +/- 0.0007616 min 0.001341707 max 0.005147998 sum 0.319797066
# range, mid point, percentile, count
>= 0.00134171 <= 0.002 , 0.00167085 , 3.00, 3
> 0.002 <= 0.003 , 0.0025 , 32.00, 29
> 0.003 <= 0.004 , 0.0035 , 88.00, 56
> 0.004 <= 0.005 , 0.0045 , 98.00, 10
> 0.005 <= 0.005148 , 0.005074 , 100.00, 2
# target 50% 0.00332143
# target 75% 0.00376786
# target 90% 0.0042
# target 99% 0.005074
# target 99.9% 0.0051406
Error cases : no data
# Socket and IP used for each connection:
[0]   1 socket used, resolved to 10.96.38.177:80, connection timing : count 1 avg 0.000317804 +/- 0 min 0.000317804 max 0.000317804 sum 0.000317804
[1]   1 socket used, resolved to 10.96.38.177:80, connection timing : count 1 avg 0.000253547 +/- 0 min 0.000253547 max 0.000253547 sum 0.000253547
[2]   1 socket used, resolved to 10.96.38.177:80, connection timing : count 1 avg 0.000200048 +/- 0 min 0.000200048 max 0.000200048 sum 0.000200048
[3]   1 socket used, resolved to 10.96.38.177:80, connection timing : count 1 avg 0.000282401 +/- 0 min 0.000282401 max 0.000282401 sum 0.000282401
Connection time histogram (s) : count 4 avg 0.00026345 +/- 4.31e-05 min 0.000200048 max 0.000317804 sum 0.0010538
# range, mid point, percentile, count
>= 0.000200048 <= 0.000317804 , 0.000258926 , 100.00, 4
# target 50% 0.0002393
# target 75% 0.000278552
# target 90% 0.000302103
# target 99% 0.000316234
# target 99.9% 0.000317647
Sockets used: 4 (for perfect keepalive, would be 4)
Uniform: false, Jitter: false, Catchup allowed: true
IP addresses distribution:
10.96.38.177:80: 4
Code 200 : 100 (100.0 %)
Response Header Sizes : count 100 avg 245 +/- 0 min 245 max 245 sum 24500
Response Body/Total Sizes : count 100 avg 698 +/- 0 min 698 max 698 sum 69800
All done 100 calls (plus 0 warmup) 3.198 ms avg, 10.0 qps
pod "bench" deleted from zt-lab namespace
Running Fortio benchmark for a denied endpoint request
All commands and output from this session will be recorded in container logs, including credentials and sensitive information passed through the command prompt.
If you don't see a command prompt, try pressing enter.
{"ts":1777747665.933569,"level":"warn","r":39,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":1,"run":0}
{"ts":1777747665.933595,"level":"warn","r":38,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":0,"run":0}
{"ts":1777747665.933602,"level":"warn","r":41,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":3,"run":0}
{"ts":1777747665.933796,"level":"warn","r":40,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":2,"run":0}
{"ts":1777747666.936898,"level":"warn","r":39,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":1,"run":0}
{"ts":1777747666.937828,"level":"warn","r":41,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":3,"run":0}
{"ts":1777747666.937955,"level":"warn","r":40,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":2,"run":0}
{"ts":1777747666.938134,"level":"warn","r":38,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":0,"run":0}
{"ts":1777747667.937022,"level":"warn","r":39,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":1,"run":0}
{"ts":1777747667.937347,"level":"info","r":39,"file":"periodic.go","line":882,"msg":"T001 ended after 4.005919309s : 5 calls. qps=1.2481529492535266"}
{"ts":1777747667.937487,"level":"warn","r":40,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":2,"run":0}
{"ts":1777747667.937526,"level":"warn","r":41,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":3,"run":0}
{"ts":1777747667.937589,"level":"warn","r":38,"file":"http_client.go","line":1159,"msg":"Non ok http code","code":403,"status":"HTTP/1.1 403","thread":0,"run":0}
{"ts":1777747667.937724,"level":"info","r":40,"file":"periodic.go","line":882,"msg":"T002 ended after 4.006344132s : 5 calls. qps=1.2480205981466597"}
{"ts":1777747667.937859,"level":"info","r":38,"file":"periodic.go","line":882,"msg":"T000 ended after 4.006472376s : 5 calls. qps=1.247980649998122"}
{"ts":1777747667.938154,"level":"info","r":41,"file":"periodic.go","line":882,"msg":"T003 ended after 4.006781786s : 5 calls. qps=1.2478842789668205"}
Ended after 4.006996885s : 20 calls. qps=4.9913
{"ts":1777747667.938468,"level":"info","r":1,"file":"periodic.go","line":598,"msg":"Run ended","run":0,"elapsed":4006996885,"calls":20,"qps":4.991269165910519}
Sleep times : count 16 avg 0.99606441 +/- 0.002375 min 0.992824341 max 0.999100852 sum 15.9370306
Aggregated Function Time : count 20 avg 0.0039254195 +/- 0.002324 min 0.000863757 max 0.006604531 sum 0.078508391
# range, mid point, percentile, count
>= 0.000863757 <= 0.001 , 0.000931879 , 15.00, 3
> 0.001 <= 0.002 , 0.0015 , 40.00, 5
> 0.004 <= 0.005 , 0.0045 , 45.00, 1
> 0.005 <= 0.006 , 0.0055 , 80.00, 7
> 0.006 <= 0.00660453 , 0.00630227 , 100.00, 4
# target 50% 0.00514286
# target 75% 0.00585714
# target 90% 0.00630227
# target 99% 0.0065743
# target 99.9% 0.00660151
Error cases : count 20 avg 0.0039254195 +/- 0.002324 min 0.000863757 max 0.006604531 sum 0.078508391
# range, mid point, percentile, count
>= 0.000863757 <= 0.001 , 0.000931879 , 15.00, 3
> 0.001 <= 0.002 , 0.0015 , 40.00, 5
> 0.004 <= 0.005 , 0.0045 , 45.00, 1
> 0.005 <= 0.006 , 0.0055 , 80.00, 7
> 0.006 <= 0.00660453 , 0.00630227 , 100.00, 4
# target 50% 0.00514286
# target 75% 0.00585714
# target 90% 0.00630227
# target 99% 0.0065743
# target 99.9% 0.00660151
# Socket and IP used for each connection:
[0]   5 socket used, resolved to 10.96.38.177:80, connection timing : count 5 avg 0.0008272352 +/- 0.0004606 min 0.000161559 max 0.001290847 sum 0.004136176
[1]   5 socket used, resolved to 10.96.38.177:80, connection timing : count 5 avg 0.0007633038 +/- 0.0004249 min 0.000177903 max 0.001243239 sum 0.003816519
[2]   5 socket used, resolved to 10.96.38.177:80, connection timing : count 5 avg 0.0009115126 +/- 0.0006171 min 0.000294603 max 0.001957641 sum 0.004557563
[3]   5 socket used, resolved to 10.96.38.177:80, connection timing : count 5 avg 0.0006967356 +/- 0.0003466 min 0.000207732 max 0.001083818 sum 0.003483678
Connection time histogram (s) : count 20 avg 0.0007996968 +/- 0.0004793 min 0.000161559 max 0.001957641 sum 0.015993936
# range, mid point, percentile, count
>= 0.000161559 <= 0.001 , 0.000580779 , 60.00, 12
> 0.001 <= 0.00195764 , 0.00147882 , 100.00, 8
# target 50% 0.000847556
# target 75% 0.00135912
# target 90% 0.00171823
# target 99% 0.0019337
# target 99.9% 0.00195525
Sockets used: 20 (for perfect keepalive, would be 4)
Uniform: false, Jitter: false, Catchup allowed: true
IP addresses distribution:
10.96.38.177:80: 20
Code 403 : 20 (100.0 %)
Response Header Sizes : count 20 avg 0 +/- 0 min 0 max 0 sum 0
Response Body/Total Sizes : count 20 avg 139 +/- 0 min 139 max 139 sum 2780
All done 20 calls (plus 0 warmup) 3.925 ms avg, 5.0 qps
pod "bench-denied" deleted from zt-lab namespace
```

### Fortio result interpretation
- **Control-plane intent vs data-plane evidence**
  - The L7 `CiliumNetworkPolicy` allows ingress to `app=sensitive-api` only when all predicates match: source identity (`serviceaccount=backend-sa`), destination transport (`TCP/8080`), and HTTP constraints (`GET` on `/get`).
  - Fortio output is the data-plane evidence that these predicates are enforced at runtime.
- **Allowed flow interpretation (`/get`)**
  - `Code 200` with `Error cases : no data` indicates requests pass both identity and L7 HTTP filters and are served by the application.
  - Stable latency distribution with no non-2xx confirms policy does not introduce functional regressions for authorized traffic.
- **Denied flow interpretation (`/anything/admin`)**
  - `Code 403 : 20 (100.0%)` demonstrates deterministic rejection of unauthorized path access under load.
  - Fortio logs `Non ok http code` because benchmark tooling treats non-2xx as warnings by default; in this experiment those warnings are expected security outcomes, not failures.
- **Security and architecture significance**
  - This result validates zero-trust segmentation using workload identity (service account) instead of network location.
  - It also shows protocol-aware microsegmentation: L4 policy constrains who can reach which port/protocol, while L7 policy constrains which HTTP operations are semantically authorized after connection establishment.
- **Operational takeaway for report**
  - We can state that Cilium enforces least privilege at multiple layers with measurable behavior: authorized calls preserve availability/performance, and unauthorized calls are consistently denied (HTTP 403) without policy bypass.