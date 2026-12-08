import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  experimental: {
    // Sign-up sends the logo through a Server Action; the default limit is 1 MB.
    serverActions: { bodySizeLimit: "3mb" },
  },
};

export default nextConfig;