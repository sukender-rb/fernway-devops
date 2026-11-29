import http from 'k6/http';
import { sleep } from 'k6';

// Ramps up to 20 concurrent virtual users hitting the storefront and its
// API for 2 minutes — enough to see real movement on the Grafana dashboard
// (requests/sec, error rate, CPU) without needing a huge test.
export const options = {
  stages: [
    { duration: '30s', target: 20 },  // ramp up
    { duration: '60s', target: 20 },  // hold steady
    { duration: '30s', target: 0 },   // ramp down
  ],
};

// Pass the ingress address when you run it, e.g.:
//   k6 run -e BASE_URL=http://<your-alb-address> loadtest.js
const BASE_URL = __ENV.BASE_URL;
if (!BASE_URL) throw new Error('Set BASE_URL, e.g. k6 run -e BASE_URL=http://<alb> loadtest.js');

export default function () {
  http.get(`${BASE_URL}/`);
  http.get(`${BASE_URL}/api/products`);
  sleep(1);
}
