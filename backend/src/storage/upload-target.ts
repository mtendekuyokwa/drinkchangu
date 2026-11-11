/**
 * How the phone sends one photo. Either a raw `PUT` of the bytes with
 * [headers] (Firebase Storage signed links), or a multipart `POST` with
 * [fields] plus the bytes in the [fileField] part (Cloudinary signed uploads).
 */
export interface UploadTarget {
  url: string;
  method: 'PUT' | 'POST';
  headers: Record<string, string>;
  fields: Record<string, string>;
  /** Multipart part that carries the bytes (POST only). */
  fileField?: string;
}
