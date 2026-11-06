export interface StorageObject {
  body: ReadableStream | null;
  httpMetadata?: { contentType?: string; contentDisposition?: string };
}

export interface StorageService {
  upload(key: string, bytes: Uint8Array, contentType: string): Promise<void>;
  download(key: string): Promise<StorageObject | null>;
  delete(key: string): Promise<void>;
}

export class R2StorageService implements StorageService {
  constructor(private readonly bucket: R2Bucket) {}

  async upload(key: string, bytes: Uint8Array, contentType: string): Promise<void> {
    await this.bucket.put(key, bytes, { httpMetadata: { contentType } });
  }

  async download(key: string): Promise<StorageObject | null> {
    const object = await this.bucket.get(key);
    if (!object) return null;
    return { body: object.body, httpMetadata: object.httpMetadata };
  }

  async delete(key: string): Promise<void> {
    await this.bucket.delete(key);
  }
}
