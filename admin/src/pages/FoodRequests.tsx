import React, { useState, useMemo, useEffect } from 'react';
import { useOutletContext, useSearchParams } from 'react-router-dom';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { ModerationQueueTable } from '../components/dashboard/ModerationQueueTable';
import { FoodRequest } from '../types';
import { AdminHeader } from '../components/layout/AdminHeader';
import { formatTimeAgo } from '../lib/utils';
import {
  Clock,
  CheckCircle2,
  BarChart3,
  Plus,
  Check,
  X,
  ArrowUpRight,
  FileText,
} from 'lucide-react';

interface OutletContextType {
  handleOpenRequestModal: (req: FoodRequest) => void;
  handleOpenFoodModal: () => void;
}

export const FoodRequests: React.FC = () => {
  const { handleOpenRequestModal, handleOpenFoodModal } =
    useOutletContext<OutletContextType>();
  const { stats, requests, users, approveRequest, rejectRequest } = useAdmin();
  const { t, language } = useThemeLanguage();

  const [searchParams, setSearchParams] = useSearchParams();
  const focusId = searchParams.get('id');
  const [selectedRequestId, setSelectedRequestId] = useState<string | null>(focusId);
  const [isDeclining, setIsDeclining] = useState(false);

  useEffect(() => {
    if (focusId) {
      setSelectedRequestId(focusId);
    }
  }, [focusId]);
  const [declineReason, setDeclineReason] = useState(
    'Nutritional data requires verified portion & label values.'
  );
  const [isSubmitting, setIsSubmitting] = useState(false);

  const resolutionRate =
    stats.totalRequests > 0
      ? Math.round(
          ((stats.approvedRequests + stats.rejectedRequests) /
            stats.totalRequests) *
            100
        )
      : 100;

  const activeSpotlight = useMemo(() => {
    if (selectedRequestId) {
      const explicit = requests.find((r) => r.id === selectedRequestId);
      if (explicit) return explicit;
    }
    return requests.find((r) => r.status === 'pending') || requests[0] || null;
  }, [requests, selectedRequestId]);

  useEffect(() => {
    setIsDeclining(false);
  }, [activeSpotlight?.id]);

  const submitterInfo = useMemo(() => {
    if (!activeSpotlight) return { name: 'Calora User', avatar: undefined };
    const matched = users.find((u) => u.id === activeSpotlight.user_id);
    const name =
      activeSpotlight.submitter_name && activeSpotlight.submitter_name !== 'Community Member'
        ? activeSpotlight.submitter_name
        : matched?.name || activeSpotlight.submitter_name || 'Calora User';
    return {
      name,
      avatar: activeSpotlight.submitter_avatar || matched?.avatar_url,
    };
  }, [activeSpotlight, users]);

  const macroBreakdown = useMemo(() => {
    if (!activeSpotlight) return { pPct: 33, cPct: 34, fPct: 33 };
    const pKcal = Math.max(0, (activeSpotlight.protein_g || 0) * 4);
    const cKcal = Math.max(0, (activeSpotlight.carbs_g || 0) * 4);
    const fKcal = Math.max(0, (activeSpotlight.fat_g || 0) * 9);
    const total = pKcal + cKcal + fKcal;
    if (total <= 0) return { pPct: 33, cPct: 34, fPct: 33 };
    const pPct = Math.round((pKcal / total) * 100);
    const cPct = Math.round((cKcal / total) * 100);
    const fPct = Math.max(0, 100 - pPct - cPct);
    return { pPct, cPct, fPct };
  }, [activeSpotlight]);

  const handleApproveInline = async () => {
    if (!activeSpotlight || isSubmitting) return;
    setIsSubmitting(true);
    await approveRequest(activeSpotlight.id);
    setIsSubmitting(false);
  };

  const handleConfirmDecline = async () => {
    if (!activeSpotlight || isSubmitting) return;
    setIsSubmitting(true);
    await rejectRequest(
      activeSpotlight.id,
      declineReason.trim() || 'Nutritional data incomplete'
    );
    setIsSubmitting(false);
    setIsDeclining(false);
  };

  const quickDeclineChips =
    language === 'id'
      ? ['Data kalori tidak wajar', 'Makro belum lengkap', 'Duplikat menu katalog']
      : ['Unrealistic calorie estimate', 'Incomplete macro breakdown', 'Duplicate catalog item'];

  return (
    <div className="space-y-6 font-sans pb-12">
      {/* ── HEADER WITH SEARCH + EN|ID + CTA ──────────────────────── */}
      <AdminHeader
        title={t('requestsPageTitle')}
        subtitle={t('requestsPageSubtitle')}
        actionLabel={t('addFoodManually')}
        onAction={handleOpenFoodModal}
        actionIcon={Plus}
        showSearch={true}
      />

      {/* ── 4-CARD CALORA PAGE 1 KPI STRIP ─────────────────────────── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-5">
        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {t('pendingTab')}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {stats.pendingRequests}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#0B1B10] text-[#4ADE80] dark:bg-[#B8FF3B] dark:text-[#0C2417] flex items-center justify-center shrink-0">
            <Clock className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {t('approvedTab')}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {stats.approvedRequests}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
            <CheckCircle2 className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {language === 'id' ? 'Ditolak' : 'Rejected'}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {stats.rejectedRequests}
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#5E6D61] dark:text-[#98A89A] flex items-center justify-center shrink-0">
            <X className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>

        <div className="rounded-[22px] p-5 bg-white dark:bg-[#181E19] border border-[#E5ECE4] dark:border-[#2A342B] flex items-center justify-between gap-4">
          <div>
            <span className="text-xs font-medium text-[#5E6D61] dark:text-[#98A89A] block">
              {t('resolutionRate')}
            </span>
            <span className="text-[28px] font-bold tracking-tight tabular-nums text-[#0B1B10] dark:text-white leading-tight block mt-1">
              {resolutionRate}%
            </span>
          </div>
          <div className="w-11 h-11 rounded-full bg-[#F4F7F4] dark:bg-[#202820] text-[#3F4E43] dark:text-[#D4E2D5] flex items-center justify-center shrink-0">
            <BarChart3 className="w-5 h-5 stroke-[1.9]" />
          </div>
        </div>
      </div>

      {/* ── MASTER-DETAIL SPLIT (Queue Table + White/Gray Monochrome Inspector Form) ── */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6 items-start">
        <div className="xl:col-span-8 min-w-0">
          <ModerationQueueTable
            onOpenRequestModal={handleOpenRequestModal}
            selectedRequestId={activeSpotlight?.id || null}
            onSelectRequest={(req) => {
              setSelectedRequestId(req.id);
              setSearchParams({ id: req.id }, { replace: true });
            }}
            isFullPage={true}
          />
        </div>

        {/* Right: Apple Health–inspired White & Cool-Gray Submission Review Form */}
        <aside className="xl:col-span-4 rounded-[24px] p-6 bg-white dark:bg-[#1C1C1E] text-[#1C1C1E] dark:text-white border border-[#E5E5EA] dark:border-[#2C2C2E] shadow-xs flex flex-col gap-5">
          {activeSpotlight ? (
            <div key={activeSpotlight.id} className="space-y-5 animate-row-in">
              {/* Top Status & Full Inspect Action */}
              <div className="flex items-center justify-between gap-2">
                <span
                  className={`inline-flex items-center space-x-1.5 px-3 py-1 rounded-full text-[11px] font-semibold border ${
                    activeSpotlight.status === 'pending'
                      ? 'bg-[#F2F2F7] dark:bg-[#2C2C2E] border-[#E5E5EA] dark:border-[#38383A] text-[#3A3A3C] dark:text-zinc-200'
                      : activeSpotlight.status === 'approved'
                      ? 'bg-[#1C1C1E] border-[#1C1C1E] text-white dark:bg-white dark:border-white dark:text-[#1C1C1E]'
                      : 'bg-[#F2F2F7] dark:bg-[#2C2C2E] border-[#E5E5EA] dark:border-[#38383A] text-[#6E6E73] dark:text-zinc-400'
                  }`}
                >
                  <span
                    className={`w-1.5 h-1.5 rounded-full ${
                      activeSpotlight.status === 'pending'
                        ? 'bg-[#8E8E93]'
                        : activeSpotlight.status === 'approved'
                        ? 'bg-current'
                        : 'bg-[#8E8E93]'
                    }`}
                  />
                  <span>
                    {activeSpotlight.status === 'pending'
                      ? language === 'id'
                        ? 'Menunggu Tinjauan'
                        : 'Pending Review'
                      : activeSpotlight.status === 'approved'
                      ? language === 'id'
                        ? 'Disetujui'
                        : 'Approved'
                      : language === 'id'
                      ? 'Ditolak'
                      : 'Declined'}
                  </span>
                </span>

                <button
                  type="button"
                  onClick={() => handleOpenRequestModal(activeSpotlight)}
                  title={language === 'id' ? 'Buka detail lengkap' : 'Open full details'}
                  className="inline-flex items-center space-x-1 px-3 py-1 rounded-full bg-[#F2F2F7] hover:bg-[#E5E5EA] dark:bg-[#2C2C2E] dark:hover:bg-[#3A3A3C] text-[11px] font-semibold text-[#3A3A3C] dark:text-zinc-200 transition-colors cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#1C1C1E] dark:focus-visible:ring-white"
                >
                  <span>{language === 'id' ? 'Buka Detail' : 'Open Details'}</span>
                  <ArrowUpRight className="w-3 h-3" />
                </button>
              </div>

              {/* Dish Headline & Meta */}
              <div>
                <h2 className="text-[22px] font-bold tracking-tight text-[#1C1C1E] dark:text-white leading-snug">
                  {activeSpotlight.food_name}
                </h2>
                <div className="flex items-center flex-wrap gap-2 mt-2 text-xs text-[#6E6E73] dark:text-[#98989D]">
                  <span className="px-2.5 py-0.5 rounded-full bg-[#F2F2F7] dark:bg-[#2C2C2E] text-[#1C1C1E] dark:text-zinc-200 font-medium">
                    {activeSpotlight.category || activeSpotlight.category_name || 'Food'}
                  </span>
                  <span>·</span>
                  <span>{activeSpotlight.serving_label || '1 portion'}</span>
                </div>
              </div>

              {/* Apple Health Grouped Inset Surface */}
              <div className="rounded-2xl bg-[#F2F2F7] dark:bg-[#2C2C2E]/80 border border-[#E5E5EA] dark:border-[#38383A] divide-y divide-[#E5E5EA] dark:divide-[#38383A] overflow-hidden">
                {/* Submitter Row */}
                <div className="px-4 py-3 flex items-center justify-between gap-3">
                  <div className="flex items-center space-x-2.5 min-w-0">
                    <div className="relative w-7 h-7 rounded-full bg-white dark:bg-[#3A3A3C] border border-black/5 dark:border-white/10 text-[#1C1C1E] dark:text-white text-[11px] font-bold flex items-center justify-center shrink-0 overflow-hidden">
                      {submitterInfo.avatar && (
                        <img
                          src={submitterInfo.avatar}
                          alt={submitterInfo.name}
                          className="w-full h-full object-cover absolute inset-0"
                          onError={(e) => {
                            (e.currentTarget as HTMLElement).style.display = 'none';
                          }}
                        />
                      )}
                      <span>{submitterInfo.name?.[0]?.toUpperCase() || 'U'}</span>
                    </div>
                    <div className="min-w-0">
                      <span className="text-[11px] text-[#8E8E93] block leading-none">
                        {language === 'id' ? 'Pengirim' : 'Submitted by'}
                      </span>
                      <span className="text-xs font-semibold text-[#1C1C1E] dark:text-white truncate block mt-0.5">
                        {submitterInfo.name}
                      </span>
                    </div>
                  </div>
                  <span className="text-[11px] font-medium text-[#8E8E93] shrink-0">
                    {formatTimeAgo(activeSpotlight.created_at)}
                  </span>
                </div>

                {/* Apple Health Nutrition Energy Summary */}
                <div className="p-4 space-y-3">
                  <div className="flex items-baseline justify-between">
                    <span className="text-[11px] font-semibold tracking-wider uppercase text-[#8E8E93]">
                      {language === 'id' ? 'Total Energi' : 'Nutrition Energy'}
                    </span>
                    <div className="flex items-baseline space-x-1 tabular-nums">
                      <span className="text-[28px] leading-none font-bold tracking-tight text-[#1C1C1E] dark:text-white">
                        {activeSpotlight.calories}
                      </span>
                      <span className="text-xs font-semibold text-[#8E8E93]">kcal</span>
                    </div>
                  </div>

                  {/* Crisp Minimalist Macro Ratio Bar */}
                  <div className="space-y-1.5">
                    <div className="flex h-2.5 rounded-full overflow-hidden gap-0.5 p-0.5 bg-white dark:bg-[#1C1C1E] border border-black/[0.04] dark:border-white/5">
                      {macroBreakdown.pPct > 0 && (
                        <div
                          style={{ width: `${macroBreakdown.pPct}%` }}
                          className="h-full rounded-full bg-[#1C1C1E] dark:bg-white transition-all duration-300"
                        />
                      )}
                      {macroBreakdown.cPct > 0 && (
                        <div
                          style={{ width: `${macroBreakdown.cPct}%` }}
                          className="h-full rounded-full bg-[#71717A] dark:bg-[#98989D] transition-all duration-300"
                        />
                      )}
                      {macroBreakdown.fPct > 0 && (
                        <div
                          style={{ width: `${macroBreakdown.fPct}%` }}
                          className="h-full rounded-full bg-[#D4D4D8] dark:bg-[#52525B] transition-all duration-300"
                        />
                      )}
                    </div>
                  </div>

                  {/* Crisp White Inset Macro Cards with Minimalist Individual Bars */}
                  <div className="grid grid-cols-3 gap-2 pt-0.5">
                    <div className="rounded-xl bg-white dark:bg-[#1C1C1E] border border-black/[0.04] dark:border-white/5 px-3 py-2.5 shadow-2xs space-y-2">
                      <div className="flex items-center justify-between text-[11px] font-medium text-[#6E6E73] dark:text-[#98989D]">
                        <span>Protein</span>
                        <span className="text-[10px] font-semibold tabular-nums text-[#8E8E93]">
                          {macroBreakdown.pPct}%
                        </span>
                      </div>
                      <span className="text-base font-bold text-[#1C1C1E] dark:text-white tabular-nums block leading-none">
                        {activeSpotlight.protein_g}g
                      </span>
                      <div className="h-1.5 rounded-full bg-[#F2F2F7] dark:bg-[#2C2C2E] overflow-hidden">
                        <div
                          style={{ width: `${Math.max(activeSpotlight.protein_g > 0 ? 8 : 0, macroBreakdown.pPct)}%` }}
                          className="h-full rounded-full bg-[#1C1C1E] dark:bg-white transition-all duration-300"
                        />
                      </div>
                    </div>

                    <div className="rounded-xl bg-white dark:bg-[#1C1C1E] border border-black/[0.04] dark:border-white/5 px-3 py-2.5 shadow-2xs space-y-2">
                      <div className="flex items-center justify-between text-[11px] font-medium text-[#6E6E73] dark:text-[#98989D]">
                        <span>Carbs</span>
                        <span className="text-[10px] font-semibold tabular-nums text-[#8E8E93]">
                          {macroBreakdown.cPct}%
                        </span>
                      </div>
                      <span className="text-base font-bold text-[#1C1C1E] dark:text-white tabular-nums block leading-none">
                        {activeSpotlight.carbs_g}g
                      </span>
                      <div className="h-1.5 rounded-full bg-[#F2F2F7] dark:bg-[#2C2C2E] overflow-hidden">
                        <div
                          style={{ width: `${Math.max(activeSpotlight.carbs_g > 0 ? 8 : 0, macroBreakdown.cPct)}%` }}
                          className="h-full rounded-full bg-[#71717A] dark:bg-[#98989D] transition-all duration-300"
                        />
                      </div>
                    </div>

                    <div className="rounded-xl bg-white dark:bg-[#1C1C1E] border border-black/[0.04] dark:border-white/5 px-3 py-2.5 shadow-2xs space-y-2">
                      <div className="flex items-center justify-between text-[11px] font-medium text-[#6E6E73] dark:text-[#98989D]">
                        <span>Fat</span>
                        <span className="text-[10px] font-semibold tabular-nums text-[#8E8E93]">
                          {macroBreakdown.fPct}%
                        </span>
                      </div>
                      <span className="text-base font-bold text-[#1C1C1E] dark:text-white tabular-nums block leading-none">
                        {activeSpotlight.fat_g}g
                      </span>
                      <div className="h-1.5 rounded-full bg-[#F2F2F7] dark:bg-[#2C2C2E] overflow-hidden">
                        <div
                          style={{ width: `${Math.max(activeSpotlight.fat_g > 0 ? 8 : 0, macroBreakdown.fPct)}%` }}
                          className="h-full rounded-full bg-[#A1A1AA] dark:bg-[#636366] transition-all duration-300"
                        />
                      </div>
                    </div>
                  </div>
                </div>

                {/* Submission Notes Row */}
                <div className="px-4 py-3 flex items-start space-x-2.5 bg-white/60 dark:bg-[#1C1C1E]/60">
                  <FileText className="w-3.5 h-3.5 text-[#8E8E93] mt-0.5 shrink-0" />
                  <p className="text-xs text-[#6E6E73] dark:text-zinc-300 leading-relaxed">
                    {activeSpotlight.notes ||
                      (language === 'id'
                        ? 'Dikirim dari formulir aplikasi mobile Calora. Disetujui akan masuk ke katalog makanan publik.'
                        : 'Submitted from Calora mobile food form. Approval publishes directly to the public catalog.')}
                  </p>
                </div>
              </div>

              {/* Inline Apple-style Decline Feedback Sheet */}
              {isDeclining && activeSpotlight.status === 'pending' && (
                <div className="rounded-2xl bg-[#F2F2F7] dark:bg-[#2C2C2E] border border-[#E5E5EA] dark:border-[#38383A] p-4 space-y-3 animate-row-in">
                  <div className="flex items-center justify-between">
                    <span className="text-xs font-semibold text-[#1C1C1E] dark:text-white">
                      {language === 'id' ? 'Alasan Penolakan' : 'Decline Feedback'}
                    </span>
                    <button
                      type="button"
                      onClick={() => setIsDeclining(false)}
                      aria-label="Close feedback form"
                      className="text-[#8E8E93] hover:text-[#1C1C1E] dark:hover:text-white cursor-pointer"
                    >
                      <X className="w-3.5 h-3.5" />
                    </button>
                  </div>
                  <div className="flex flex-wrap gap-1.5">
                    {quickDeclineChips.map((chip) => (
                      <button
                        key={chip}
                        type="button"
                        onClick={() => setDeclineReason(chip)}
                        className={`text-[11px] px-2.5 py-1 rounded-full border transition-colors cursor-pointer ${
                          declineReason === chip
                            ? 'bg-[#1C1C1E] border-[#1C1C1E] text-white dark:bg-white dark:border-white dark:text-[#1C1C1E] font-semibold'
                            : 'bg-white dark:bg-[#1C1C1E] border-[#E5E5EA] dark:border-[#38383A] text-[#3A3A3C] dark:text-zinc-300 hover:bg-[#FAFAFA]'
                        }`}
                      >
                        {chip}
                      </button>
                    ))}
                  </div>
                  <textarea
                    value={declineReason}
                    onChange={(e) => setDeclineReason(e.target.value)}
                    rows={2}
                    className="w-full text-xs p-3 rounded-xl bg-white dark:bg-[#1C1C1E] border border-[#E5E5EA] dark:border-[#38383A] text-[#1C1C1E] dark:text-white placeholder-[#8E8E93] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#1C1C1E] dark:focus-visible:ring-white"
                    placeholder={
                      language === 'id'
                        ? 'Tambahkan catatan singkat untuk pengguna...'
                        : 'Brief note shown to contributor...'
                    }
                  />
                </div>
              )}

              {/* Actions */}
              {activeSpotlight.status === 'pending' ? (
                isDeclining ? (
                  <div className="flex items-center space-x-2.5">
                    <button
                      type="button"
                      onClick={() => setIsDeclining(false)}
                      disabled={isSubmitting}
                      className="px-4 py-2.5 rounded-xl bg-[#F2F2F7] hover:bg-[#E5E5EA] dark:bg-[#2C2C2E] dark:hover:bg-[#3A3A3C] text-xs font-semibold text-[#1C1C1E] dark:text-zinc-200 transition-colors cursor-pointer"
                    >
                      {language === 'id' ? 'Batal' : 'Cancel'}
                    </button>
                    <button
                      type="button"
                      onClick={handleConfirmDecline}
                      disabled={isSubmitting}
                      className="flex-1 py-2.5 rounded-xl bg-[#FF3B30] hover:bg-rose-600 text-white text-xs sm:text-sm font-semibold cursor-pointer transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#FF3B30]"
                    >
                      {language === 'id' ? 'Konfirmasi Tolak' : 'Confirm Decline'}
                    </button>
                  </div>
                ) : (
                  <div className="flex items-center space-x-2.5">
                    <button
                      type="button"
                      onClick={handleApproveInline}
                      disabled={isSubmitting}
                      className="flex-1 py-2.5 px-4 rounded-xl bg-[#1C1C1E] hover:bg-[#2C2C2E] dark:bg-white dark:hover:bg-[#F2F2F7] text-white dark:text-[#1C1C1E] text-xs sm:text-sm font-semibold flex items-center justify-center space-x-1.5 cursor-pointer transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#1C1C1E] dark:focus-visible:ring-white"
                    >
                      <Check className="w-4 h-4 stroke-[2.2]" />
                      <span>{language === 'id' ? 'Setujui & Terbitkan' : 'Approve & Publish'}</span>
                    </button>
                    <button
                      type="button"
                      onClick={() => setIsDeclining(true)}
                      disabled={isSubmitting}
                      className="px-5 py-2.5 rounded-xl bg-[#F2F2F7] hover:bg-[#E5E5EA] dark:bg-[#2C2C2E] dark:hover:bg-[#3A3A3C] text-[#1C1C1E] dark:text-white text-xs sm:text-sm font-semibold cursor-pointer transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#1C1C1E] dark:focus-visible:ring-white"
                    >
                      {language === 'id' ? 'Tolak' : 'Decline'}
                    </button>
                  </div>
                )
              ) : (
                <button
                  type="button"
                  onClick={() => handleOpenRequestModal(activeSpotlight)}
                  className="w-full py-2.5 rounded-xl bg-[#F2F2F7] hover:bg-[#E5E5EA] dark:bg-[#2C2C2E] dark:hover:bg-[#3A3A3C] text-[#1C1C1E] dark:text-white text-xs sm:text-sm font-semibold cursor-pointer transition-colors"
                >
                  {language === 'id' ? 'Lihat Detail Pengajuan' : 'Open Submission Details'}
                </button>
              )}
            </div>
          ) : (
            <p className="text-sm text-[#8E8E93] py-8 text-center">
              No submissions in queue.
            </p>
          )}
        </aside>
      </div>
    </div>
  );
};
