import {defineConfig} from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  // musio09.github.io/mus is a project site, so assets live under /mus/.
  base: '/mus/',
  plugins: [react()],
  server: {host: '0.0.0.0', allowedHosts: true},
});
