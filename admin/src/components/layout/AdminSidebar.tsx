import React, { useState, useEffect, useRef } from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import {
  LayoutGrid,
  Utensils,
  Layers,
  Inbox,
  TrendingUp,
  UsersRound,
  Settings as SettingsIcon,
  Search,
  PanelLeftClose,
  PanelLeftOpen,
  SunMedium,
  Moon,
  X,
  LogOut,
  type LucideIcon,
} from 'lucide-react';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { useAdmin } from '../../context/AdminContext';
import iconLogoImg from '../../assets/Icon_logo.png';
import fullLogoImg from '../../assets/full_logo.png';

interface AdminSidebarProps {
  onOpenFoodModal?: () => void;
  isMobileOpen?: boolean;
  onCloseMobile?: () => void;
}

export const AdminSidebar: React.FC<AdminSidebarProps> = ({
  isMobileOpen = false,
  onCloseMobile,
}) => {
  const [isExpanded, setIsExpanded] = useState<boolean>(() => {
    try {
      const saved = localStorage.getItem('calora_admin_sidebar_expanded');
      return saved !== null ? saved === 'true' : true;
    } catch {
      return true;
    }
  });

  const { isDark, toggleTheme, language, t } = useThemeLanguage();
  const { user, stats, foods, requests, categories, users, logout, searchQuery, setSearchQuery } = useAdmin();
  const navigate = useNavigate();
  const sidebarSearchRef = useRef<HTMLInputElement>(null);

  const handleSidebarSearchSubmit = (e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.key !== 'Enter') return;
    e.preventDefault();
    const q = searchQuery.trim().toLowerCase();
    if (!q) return;

    sidebarSearchRef.current?.blur();
    if (onCloseMobile) onCloseMobile();

    const matchedReq = requests.find(
      (r) =>
        r.food_name.toLowerCase().includes(q) ||
        (r.submitter_name && r.submitter_name.toLowerCase().includes(q))
    );
    const matchedFood = foods.find(
      (f) =>
        f.name.toLowerCase().includes(q) ||
        (f.category && f.category.toLowerCase().includes(q))
    );
    const matchedCategory = categories.find((c) => c.name.toLowerCase().includes(q));
    const matchedUser = users.find(
      (u) => u.name.toLowerCase().includes(q) || (u.email && u.email.toLowerCase().includes(q))
    );

    if (matchedFood) {
      navigate('/foods');
    } else if (matchedReq) {
      navigate(`/food-requests?id=${encodeURIComponent(matchedReq.id)}`);
    } else if (matchedCategory) {
      navigate('/categories');
    } else if (matchedUser) {
      navigate('/users');
    } else {
      navigate('/foods');
    }
  };

  const handleToggleExpand = () => {
    setIsExpanded((prev) => {
      const next = !prev;
      try {
        localStorage.setItem('calora_admin_sidebar_expanded', String(next));
      } catch {
        // ignore storage restrictions
      }
      return next;
    });
  };

  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'b') {
        e.preventDefault();
        handleToggleExpand();
      } else if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        sidebarSearchRef.current?.focus();
      }
    };
    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, []);

  const primaryNavItems = [
    {
      to: '/dashboard',
      label: language === 'id' ? 'Dasbor' : 'Dashboard',
      icon: LayoutGrid,
      badge: null,
    },
    {
      to: '/foods',
      label: language === 'id' ? 'Makanan & Barcode' : 'Foods & Barcodes',
      icon: Utensils,
      badge: null,
    },
    {
      to: '/categories',
      label: language === 'id' ? 'Kategori' : 'Categories',
      icon: Layers,
      badge: null,
    },
    {
      to: '/food-requests',
      label: language === 'id' ? 'Permintaan Makanan' : 'Food Requests',
      icon: Inbox,
      badge: stats.pendingRequests > 0 ? stats.pendingRequests : null,
    },
    {
      to: '/analytics',
      label: language === 'id' ? 'Analitik' : 'Analytics',
      icon: TrendingUp,
      badge: null,
    },
    {
      to: '/users',
      label: language === 'id' ? 'Pengguna & Pro' : 'Users & Pro',
      icon: UsersRound,
      badge: null,
    },
  ];

  const handleNavClick = () => {
    if (onCloseMobile) onCloseMobile();
  };

  const isWide = isExpanded || isMobileOpen;

  const initials =
    (user?.name || 'Calora Admin')
      .trim()
      .split(/\s+/)
      .slice(0, 2)
      .map((p) => p[0]?.toUpperCase() || '')
      .join('') || 'CA';

  const renderNavLink = (item: {
    to: string;
    label: string;
    icon: LucideIcon;
    badge: number | null;
  }) => {
    const Icon = item.icon;
    return (
      <NavLink
        key={item.to}
        to={item.to}
        onClick={handleNavClick}
        className={({ isActive }) =>
          `relative flex items-center h-10 transition-all duration-200 group cursor-pointer active:scale-[0.98] focus-visible:ring-2 focus-visible:ring-[#4ADE80] focus-visible:outline-none ${
            isWide
              ? `px-3.5 rounded-[10px] gap-2.5 text-[13px] ${
                  isActive
                    ? 'bg-[#183220] text-white font-semibold border border-[#284D33]'
                    : 'text-[#A3B8A8] font-medium hover:text-white hover:bg-white/[0.04] border border-transparent'
                }`
              : `justify-center w-10 mx-auto rounded-[10px] ${
                  isActive
                    ? 'bg-[#183220] text-[#4ADE80] font-semibold border border-[#284D33]'
                    : 'text-[#A3B8A8] hover:text-white hover:bg-white/[0.04] border border-transparent'
                }`
          }`
        }
      >
        {({ isActive }) => (
          <>
            <Icon
              strokeWidth={1.9}
              className={`w-[17px] h-[17px] shrink-0 transition-colors duration-200 ${
                isActive ? 'text-[#4ADE80]' : 'text-[#8FA895] group-hover:text-white'
              }`}
            />

            {isWide && (
              <span className="truncate flex-1 tracking-tight whitespace-nowrap overflow-hidden">
                {item.label}
              </span>
            )}

            {isWide && item.badge !== null && (
              <span className="min-w-[20px] h-[18px] px-1.5 rounded-full bg-[#22C55E] text-[#09170D] text-[11px] font-bold flex items-center justify-center shrink-0">
                {item.badge}
              </span>
            )}

            {!isWide && item.badge !== null && (
              <span
                className="absolute top-1.5 right-1.5 w-2 h-2 rounded-full bg-[#22C55E] ring-2 ring-[#0B1B10] pointer-events-none"
                aria-label={`${item.badge} notifications`}
              />
            )}

            {!isWide && (
              <div
                role="tooltip"
                className="absolute left-full ml-3 px-3 py-1.5 rounded-xl bg-[#112417] text-white text-xs font-semibold whitespace-nowrap shadow-xl border border-white/10 opacity-0 -translate-x-1 pointer-events-none group-hover:opacity-100 group-hover:translate-x-0 group-focus-visible:opacity-100 group-focus-visible:translate-x-0 transition-all duration-200 z-50 flex items-center space-x-1.5"
              >
                <span>{item.label}</span>
                {item.badge !== null && (
                  <span className="px-1.5 py-0.5 rounded-full bg-[#22C55E] text-[#09170D] text-[10px] font-bold">
                    {item.badge}
                  </span>
                )}
              </div>
            )}
          </>
        )}
      </NavLink>
    );
  };

  return (
    <>
      {isMobileOpen && (
        <div
          onClick={onCloseMobile}
          className="fixed inset-0 bg-black/60 z-40 backdrop-blur-xs md:hidden transition-opacity duration-300"
          aria-hidden="true"
        />
      )}

      {/* ── CALORA OBSIDIAN EMERALD SIDEBAR RAIL ── */}
      <aside
        className={`bg-[#0B1B10] dark:bg-[#071009] text-gray-300 flex flex-col justify-between py-6 select-none shrink-0 transition-[width,padding] duration-350 ease-[cubic-bezier(0.22,1,0.36,1)] h-full z-50 relative ${
          isMobileOpen
            ? 'fixed top-0 left-0 bottom-0 w-[256px] px-[18px] shadow-2xl flex z-50 border-r border-white/10'
            : 'hidden md:flex'
        } ${
          !isMobileOpen &&
          (isExpanded ? 'w-[244px] px-[18px]' : 'w-[80px] px-2.5 items-center')
        }`}
      >
        {isMobileOpen && (
          <button
            onClick={onCloseMobile}
            aria-label="Close navigation"
            className="md:hidden absolute right-3.5 top-5 p-1.5 rounded-full text-gray-400 hover:text-white hover:bg-white/[0.05] cursor-pointer"
          >
            <X className="w-5 h-5 stroke-[2]" />
          </button>
        )}

        {/* ── TOP: CALORA LOGO + SEARCH BAR (Matches Figma 395:1056) ── */}
        <div
          className={`w-full shrink-0 ${
            isWide ? 'mb-5 space-y-5' : 'mb-3 space-y-2.5 flex flex-col items-center'
          }`}
        >
          <div
            className={`flex items-center w-full h-10 ${
              isWide ? 'justify-between pl-2.5 pr-0.5' : 'justify-center'
            }`}
          >
            <div
              onClick={() => {
                navigate('/dashboard');
                handleNavClick();
              }}
              className="flex items-center cursor-pointer transition-transform active:scale-95"
              title="Calora"
            >
              {isWide ? (
                <img
                  src={fullLogoImg}
                  alt="Calora Logo"
                  className="h-[34px] w-auto object-contain select-none"
                  onError={(e) => {
                    (e.target as HTMLImageElement).src = '/full_logo.png';
                  }}
                />
              ) : (
                <img
                  src={iconLogoImg}
                  alt="Calora Icon"
                  className="w-8 h-8 object-contain select-none"
                  onError={(e) => {
                    (e.target as HTMLImageElement).src = '/Icon_logo.png';
                  }}
                />
              )}
            </div>

            {isWide && !isMobileOpen && (
              <button
                onClick={handleToggleExpand}
                aria-expanded={isExpanded}
                aria-label={t('collapseSidebar')}
                title={`${t('collapseSidebar')} (Ctrl+B)`}
                className="hidden md:flex w-8 h-8 rounded-[9px] text-[#8CA693] hover:text-white hover:bg-white/[0.06] items-center justify-center transition-colors cursor-pointer active:scale-95 focus-visible:ring-2 focus-visible:ring-[#4ADE80] focus-visible:outline-none shrink-0"
              >
                <PanelLeftClose className="w-4 h-4 stroke-[1.75]" />
              </button>
            )}
          </div>

          {!isWide && !isMobileOpen && (
            <button
              onClick={handleToggleExpand}
              aria-expanded={isExpanded}
              aria-label={t('expandSidebar')}
              title={`${t('expandSidebar')} (Ctrl+B)`}
              className="hidden md:flex relative w-10 h-9 rounded-[10px] text-[#A3B8A8] hover:text-white hover:bg-white/[0.05] items-center justify-center transition-colors cursor-pointer group active:scale-95 focus-visible:ring-2 focus-visible:ring-[#4ADE80] focus-visible:outline-none"
            >
              <PanelLeftOpen className="w-4 h-4 stroke-[1.75]" />
              <div
                role="tooltip"
                className="absolute left-full ml-3 px-3 py-1.5 rounded-xl bg-[#112417] text-white text-xs font-semibold whitespace-nowrap shadow-xl border border-white/10 opacity-0 -translate-x-1 pointer-events-none group-hover:opacity-100 group-hover:translate-x-0 group-focus-visible:opacity-100 group-focus-visible:translate-x-0 transition-all duration-200 z-50"
              >
                {t('expandSidebar')} (Ctrl+B)
              </div>
            </button>
          )}

          {/* Figma Sidebar Search Box */}
          {isWide && (
            <div className="relative px-0.5">
              <Search
                strokeWidth={1.9}
                className="w-3.5 h-3.5 absolute left-3.5 top-1/2 -translate-y-1/2 text-[#8FA895] pointer-events-none"
              />
              <input
                ref={sidebarSearchRef}
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                onKeyDown={handleSidebarSearchSubmit}
                placeholder={language === 'id' ? 'Cari makanan...' : 'Search foods...'}
                aria-label="Sidebar quick search"
                className="w-full h-[38px] rounded-[10px] bg-[#112216] border border-[#1E3624] text-xs font-normal text-white placeholder-[#A3B8A8] pl-[34px] pr-8 focus:outline-none focus:border-[#4ADE80]/60 transition-colors"
              />
              {searchQuery && (
                <button
                  type="button"
                  onClick={() => setSearchQuery('')}
                  aria-label="Clear search"
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-[#A3B8A8] hover:text-white cursor-pointer"
                >
                  <X className="w-3 h-3" />
                </button>
              )}
            </div>
          )}
        </div>

        {/* ── MIDDLE: NAVIGATION SECTION + SPACIOUS BREATHING ROOM ── */}
        <nav
          className={`flex-1 w-full flex flex-col justify-between ${
            isWide ? 'overflow-y-auto overflow-x-hidden custom-scrollbar' : 'overflow-visible'
          }`}
          aria-label="Main Navigation"
        >
          <div className="space-y-0.5">
            {isWide && (
              <p className="px-1.5 pb-2 text-[10px] font-semibold tracking-[0.06em] uppercase text-[#8CA693]">
                {language === 'id' ? 'NAVIGASI' : 'NAVIGATION'}
              </p>
            )}
            {primaryNavItems.map(renderNavLink)}
          </div>

          <div className="pt-4">
            {renderNavLink({
              to: '/settings',
              label: language === 'id' ? 'Pengaturan' : 'Settings',
              icon: SettingsIcon,
              badge: null,
            })}
          </div>
        </nav>

        {/* ── BOTTOM: SIDEBAR DIVIDER + USER ACCOUNT ── */}
        <div className="w-full pt-3.5 mt-3 border-t border-[#1C3422] shrink-0 space-y-3">
          {isWide && (
            <p className="px-1.5 text-[10px] font-semibold tracking-[0.06em] uppercase text-[#8CA693]">
              {language === 'id' ? 'AKUN ADMIN' : 'USER ACCOUNT'}
            </p>
          )}

          {isWide ? (
            <div className="flex items-center justify-between gap-2 px-1">
              <div
                onClick={() => {
                  navigate('/settings');
                  handleNavClick();
                }}
                className="flex items-center gap-2.5 min-w-0 flex-1 cursor-pointer group"
                title={user?.name || 'Calora Admin'}
              >
                <div className="w-[38px] h-[38px] rounded-full bg-[#183520] border border-[#22C55E] text-[#4ADE80] font-bold flex items-center justify-center text-[13px] shrink-0 group-hover:border-[#B8FF3B] transition-colors">
                  {initials}
                </div>
                <div className="min-w-0 flex-1">
                  <h4 className="text-[13px] font-semibold text-white truncate leading-tight group-hover:text-[#4ADE80] transition-colors">
                    {user?.name || 'Calora Admin'}
                  </h4>
                  <p className="text-[11px] font-normal text-[#A3B8A8] truncate mt-0.5">
                    {user?.email || 'admin@calora.app'}
                  </p>
                </div>
              </div>

              <div className="flex items-center space-x-0.5 shrink-0">
                <button
                  onClick={toggleTheme}
                  title={isDark ? t('switchToLight') : t('switchToDark')}
                  aria-label={isDark ? t('switchToLight') : t('switchToDark')}
                  className="w-7 h-7 rounded-[8px] flex items-center justify-center text-[#8CA693] hover:text-white hover:bg-white/[0.06] transition-colors cursor-pointer"
                >
                  {isDark ? (
                    <SunMedium className="w-3.5 h-3.5 text-[#B8FF3B]" strokeWidth={1.8} />
                  ) : (
                    <Moon className="w-3.5 h-3.5" strokeWidth={1.8} />
                  )}
                </button>
                <button
                  onClick={async () => {
                    await logout();
                  }}
                  title={t('logout')}
                  aria-label={t('logout')}
                  className="w-7 h-7 rounded-[8px] flex items-center justify-center text-[#8CA693] hover:text-rose-400 hover:bg-rose-500/10 transition-colors cursor-pointer"
                >
                  <LogOut className="w-3.5 h-3.5 stroke-[1.8]" />
                </button>
              </div>
            </div>
          ) : (
            <div className="flex flex-col items-center gap-2 relative">
              <button
                onClick={toggleTheme}
                title={isDark ? t('switchToLight') : t('switchToDark')}
                aria-label={isDark ? t('switchToLight') : t('switchToDark')}
                className="w-8 h-8 rounded-[9px] bg-[#112216] border border-[#1E3624] flex items-center justify-center text-[#A3B8A8] hover:text-white transition-colors cursor-pointer group"
              >
                {isDark ? (
                  <SunMedium className="w-3.5 h-3.5 text-[#B8FF3B]" strokeWidth={1.8} />
                ) : (
                  <Moon className="w-3.5 h-3.5" strokeWidth={1.8} />
                )}
                <div
                  role="tooltip"
                  className="absolute left-full ml-3 px-2.5 py-1 rounded-lg bg-[#112417] text-white text-xs font-semibold whitespace-nowrap shadow-xl border border-white/10 opacity-0 -translate-x-1 pointer-events-none group-hover:opacity-100 group-hover:translate-x-0 transition-all duration-200 z-50"
                >
                  {isDark ? t('switchToLight') : t('switchToDark')}
                </div>
              </button>

              <div
                onClick={() => {
                  navigate('/settings');
                  handleNavClick();
                }}
                aria-label="User Settings"
                className="w-[36px] h-[36px] rounded-full bg-[#183520] border border-[#22C55E] text-[#4ADE80] font-bold flex items-center justify-center text-xs cursor-pointer group relative"
                title={user?.name || 'Calora Admin'}
              >
                {initials}
                <div
                  role="tooltip"
                  className="absolute left-full ml-3 px-3 py-1.5 rounded-xl bg-[#112417] text-white text-xs font-semibold whitespace-nowrap shadow-xl border border-white/10 opacity-0 -translate-x-1 pointer-events-none group-hover:opacity-100 group-hover:translate-x-0 transition-all duration-200 z-50"
                >
                  {user?.name || 'Calora Admin'} ({user?.email || 'admin@calora.app'})
                </div>
              </div>

              <button
                onClick={async () => {
                  await logout();
                }}
                title={t('logout')}
                aria-label={t('logout')}
                className="w-8 h-8 rounded-[9px] flex items-center justify-center text-[#8CA693] hover:text-rose-400 hover:bg-rose-500/10 transition-colors cursor-pointer group relative"
              >
                <LogOut className="w-3.5 h-3.5 stroke-[1.8]" />
                <div
                  role="tooltip"
                  className="absolute left-full ml-3 px-2.5 py-1 rounded-lg bg-[#112417] text-rose-300 text-xs font-semibold whitespace-nowrap shadow-xl border border-white/10 opacity-0 -translate-x-1 pointer-events-none group-hover:opacity-100 group-hover:translate-x-0 transition-all duration-200 z-50"
                >
                  {t('logout')}
                </div>
              </button>
            </div>
          )}
        </div>
      </aside>
    </>
  );
};
