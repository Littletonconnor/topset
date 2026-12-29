import type { StaticImageData } from "next/image";

interface PictureProps {
  readonly src: StaticImageData;
  /** What it shows, or "" when the words beside it say the same. */
  readonly alt: string;
  readonly className?: string | undefined;
  /** True for what is on screen before any scrolling. */
  readonly first?: boolean;
}

/** One picture. Its size is known before it loads, so nothing on the page moves. */
export function Picture({ src, alt, className, first = false }: PictureProps) {
  return (
    <img
      src={src.src}
      width={src.width}
      height={src.height}
      alt={alt}
      className={className}
      loading={first ? "eager" : "lazy"}
      decoding="async"
    />
  );
}
