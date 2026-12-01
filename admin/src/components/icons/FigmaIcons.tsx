import React from 'react';

export interface FigmaIconProps {
  className?: string;
}

export const FigmaDashboardIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M2.5 6.5L8 2L13.5 6.5V13C13.5 13.55 13.05 14 12.5 14H3.5C2.95 14 2.5 13.55 2.5 13V6.5Z"
      fill="currentColor"
    />
  </svg>
);

export const FigmaFoodsIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M4.5 2V7C4.5 8 5.2 8.7 6 8.7V14M3 2V5.2C3 6 3.7 6.7 4.5 6.7C5.3 6.7 6 6 6 5.2V2M11.5 14V2C13 2 13.8 3.6 13.8 5.8C13.8 7.5 12.8 8.3 11.5 8.3"
      stroke="currentColor"
      strokeWidth="1.35"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const FigmaCategoriesIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M8 2.2L2.5 5.2L8 8.2L13.5 5.2L8 2.2Z"
      stroke="currentColor"
      strokeWidth="1.35"
      strokeLinejoin="round"
    />
    <path
      d="M2.5 8L8 11L13.5 8M2.5 10.8L8 13.8L13.5 10.8"
      stroke="currentColor"
      strokeWidth="1.35"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const FigmaRequestsIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M2.5 9.5H5.5L6.8 11.2H9.2L10.5 9.5H13.5M3.5 3.2H12.5L13.8 9.5V12.5C13.8 13.05 13.35 13.5 12.8 13.5H3.2C2.65 13.5 2.2 13.05 2.2 12.5V9.5L3.5 3.2Z"
      stroke="currentColor"
      strokeWidth="1.35"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const FigmaAnalyticsIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M2.5 11.5L6 8L9 10L13.5 4.5M13.5 7.5V4.5H10.5"
      stroke="currentColor"
      strokeWidth="1.35"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const FigmaUsersIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M8.4 5.2C8.4 6.41503 7.41503 7.4 6.2 7.4C4.98497 7.4 4 6.41503 4 5.2C4 3.98497 4.98497 3 6.2 3C7.41503 3 8.4 3.98497 8.4 5.2Z"
      stroke="currentColor"
      strokeWidth="1.35"
    />
    <path
      d="M2.5 13C2.5 10.9 4.1 9.5 6.2 9.5C8.3 9.5 9.9 10.9 9.9 13"
      stroke="currentColor"
      strokeWidth="1.35"
      strokeLinecap="round"
    />
    <path
      d="M13 5.8C13 6.73886 12.2389 7.5 11.3 7.5C10.3611 7.5 9.6 6.73886 9.6 5.8C9.6 4.86109 10.3611 4.1 11.3 4.1C12.2389 4.1 13 4.86109 13 5.8Z"
      stroke="currentColor"
      strokeWidth="1.2"
    />
    <path
      d="M11 9.8C12.5 9.8 13.7 10.8 13.7 12.6"
      stroke="currentColor"
      strokeWidth="1.2"
      strokeLinecap="round"
    />
  </svg>
);

export const FigmaSettingsIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M10.2 8C10.2 9.21508 9.21503 10.2 8 10.2C6.78497 10.2 5.8 9.21508 5.8 8C5.8 6.78502 6.78497 5.8 8 5.8C9.21503 5.8 10.2 6.78502 10.2 8Z"
      stroke="currentColor"
      strokeWidth="1.35"
    />
    <path
      d="M8 2V3.3M8 12.7V14M2 8H3.3M12.7 8H14M3.75 3.75L4.7 4.7M11.3 11.3L12.25 12.25M12.25 3.75L11.3 4.7M4.7 11.3L3.75 12.25"
      stroke="currentColor"
      strokeWidth="1.35"
      strokeLinecap="round"
    />
  </svg>
);

export const FigmaBellIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M6.5 13.5C6.8 14.1 7.4 14.5 8 14.5C8.6 14.5 9.2 14.1 9.5 13.5M12 10.5V6.5C12 4.3 10.2 2.5 8 2.5C5.8 2.5 4 4.3 4 6.5V10.5L2.5 12H13.5L12 10.5Z"
      stroke="currentColor"
      strokeWidth="1.4"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const FigmaSyncIcon: React.FC<FigmaIconProps> = ({ className = 'w-4 h-4' }) => (
  <svg viewBox="0 0 16 16" fill="none" className={className} aria-hidden="true">
    <path
      d="M13.5 8C13.4949 9.27214 13.049 10.5032 12.2382 11.4835C11.4274 12.4639 10.3018 13.1328 9.05317 13.3764C7.80453 13.62 6.51006 13.4232 5.39022 12.8195C4.27038 12.2159 3.39444 11.2427 2.91157 10.0657C2.42871 8.88874 2.36879 7.58076 2.74202 6.36457C3.11526 5.14837 3.89856 4.09917 4.95851 3.39565C6.01847 2.69214 7.28953 2.37783 8.55521 2.50625C9.82089 2.63468 11.0029 3.19789 11.9 4.1M13.5 2.5V5.2H10.8"
      stroke="currentColor"
      strokeWidth="1.4"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const FigmaSearchIcon: React.FC<FigmaIconProps> = ({ className = 'w-3.5 h-3.5' }) => (
  <svg viewBox="0 0 14 14" fill="none" className={className} aria-hidden="true">
    <path
      d="M10.4 6.2C10.4 8.5196 8.5196 10.4 6.2 10.4C3.8804 10.4 2 8.5196 2 6.2C2 3.8804 3.8804 2 6.2 2C8.5196 2 10.4 3.8804 10.4 6.2Z"
      stroke="currentColor"
      strokeWidth="1.4"
    />
    <path
      d="M9.5 9.5L12.2 12.2"
      stroke="currentColor"
      strokeWidth="1.4"
      strokeLinecap="round"
    />
  </svg>
);
