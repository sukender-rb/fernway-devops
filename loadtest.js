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

// Replace with your actual ingress address
const BASE_URL = 'http://k8s-fernway-fernwayi-58ef839848-184183160.eu-west-1.elb.amazonaws.com';

export default function () {
  http.get(`${BASE_URL}/`);
  http.get(`${BASE_URL}/api/products`);
  sleep(1);
}
