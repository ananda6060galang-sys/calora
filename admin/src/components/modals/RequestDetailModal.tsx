import React, { useEffect, useState, useMemo } from 'react';
import { createPortal } from 'react-dom';
import { FoodRequest } from '../../types';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import {
  FileText,
  X,
  Check,
  AlertCircle,
  Clock,
  RotateCcw,
} from 'lucide-react';
import { formatDate } from '../../lib/utils';

interface RequestDetailModalProps {
  request: FoodRequest | null;
  isOpen: boolean;
  onClose: () => void;
}

export const RequestDetailModal: React.FC<RequestDetailModalProps> = ({
  request,
  isOpen,
  onClose,
}) => {
  const { approveRequest, requestRevision, rejectRequest, users } = useAdmin();
  const { t, language } = useThemeLanguage();
  const [rejectReason, setRejectReason] = useState(
    'Nutritional breakdown requires standard recipe or manufacturer packaging verification.'
  );
  const [pendingAction, setPendingAction] = useState<
    null | 'approve' | 'needs_revision' | 'reject'
  >(null);
  const [validationError, setValidationError] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);

  useEffect(() => {
    setPendingAction(null);
    setValidationError('');
  }, [isOpen, request?.id]);

  const macroRatio = useMemo(() => {
    if (!request) return { pPct: 33, cPct: 34, fPct: 33 };
    const pKcal = Math.max(0, (request.protein_g || 0) * 4);
    const cKcal = Math.max(0, (request.carbs_g || 0) * 4);
    const fKcal = Math.max(0, (request.fat_g || 0) * 9);
    const total = pKcal + cKcal + fKcal;
    if (total <= 0) return { pPct: 33, cPct: 34, fPct: 33 };
    const pPct = Math.round((pKcal / total) * 100);
    const cPct = Math.round((cKcal / total) * 100);
    return { pPct, cPct, fPct: Math.max(0, 100 - pPct - cPct) };
  }, [request]);

  if (!isOpen || !request) return null;

  const submitterName =
    request.submitter_name && request.submitter_name !== 'Community Member'
      ? request.submitter_name
      : users.find((u) => u.id === request.user_id)?.name || request.submitter_name || 'Calora User';

  const submitterAvatar =
    request.submitter_avatar || users.find((u) => u.id === request.user_id)?.avatar_url;

  const handleConfirmAction = async () => {
    if (!pendingAction || isSubmitting) return;
    if (pendingAction !== 'approve' && !rejectReason.trim()) {
      setValidationError(t('moderationReasonRequired'));
      return;
    }

    try {
      setIsSubmitting(true);
      setValidationError('');
      if (pendingAction === 'approve') {
        await approveRequest(request.id);
      } else if (pendingAction === 'needs_revision') {
        await requestRevision(request.id, rejectReason.trim());
      } else {
        await rejectRequest(request.id, rejectReason.trim());
      }
      setPendingAction(null);
      onClose();
    } catch (err: any) {
      setValidationError(err?.message || 'Failed to update submission');
    } finally {
      setIsSubmitting(false);
    }
  };

  const canModerate =
    request.status === 'pending' || request.status === 'needs_revision';

  return createPortal(
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-6 bg-black/55 backdrop-blur-sm overflow-y-auto animate-fade-in">
      <div className="bg-white dark:bg-[#141A15] w-full max-w-lg rounded-[24px] shadow-2xl border border-[#E3EAE5] dark:border-[#263226] overflow-hidden flex flex-col max-h-[calc(100vh-2rem)] my-auto">
        {/* Header */}
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E4E4E7] dark:border-[#27272A] shrink-0">
          <div className="flex items-center space-x-3">
            <div className="w-9 h-9 rounded-lg bg-[#F4F4F5] dark:bg-[#1C1C20] border border-[#E4E4E7] dark:border-[#27272A] text-[#09090B] dark:text-white flex items-center justify-center">
              <FileText className="w-4 h-4 stroke-[1.9]" />
            </div>
            <div>
              <h3 className="text-base font-bold text-[#09090B] dark:text-zinc-100">
                {t('reviewModalTitle')}
              </h3>
              <p className="text-xs text-[#71717A] dark:text-zinc-400">
                {request.category || request.category_name || 'Food'} · {request.serving_label}
              </p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="w-8 h-8 rounded-lg bg-[#F4F4F5] dark:bg-[#1C1C20] text-zinc-500 hover:text-zinc-900 dark:hover:text-white flex items-center justify-center transition-colors cursor-pointer"
          >
            <X className="w-4 h-4 stroke-[2]" />
          </button>
        </div>

        {/* Content */}
        <div className="p-6 space-y-5 max-h-[75vh] overflow-y-auto">
          <div className="flex items-start justify-between gap-3">
            <div>
              <h2 className="text-2xl font-bold tracking-tight text-[#09090B] dark:text-white leading-snug">
                {request.food_name}
              </h2>
              <p className="text-xs font-medium text-[#71717A] dark:text-zinc-400 mt-1">
                {t('portionLabel')}: {request.serving_label}
              </p>
              {request.barcode && (
                <span className="inline-flex items-center mt-2 px-2 py-0.5 rounded-md text-[11px] font-mono font-semibold bg-[#F4F7F4] dark:bg-[#1C241E] border border-[#DCE5DC] dark:border-[#2C3A2E] text-[#1A4D2E] dark:text-emerald-300">
                  Barcode: {request.barcode}
                </span>
              )}
            </div>
            <span
              className={`px-2.5 py-1 text-xs font-semibold rounded-md capitalize shrink-0 border ${
                request.status === 'approved'
                  ? 'bg-[#18181B] border-[#18181B] text-white dark:bg-white dark:border-white dark:text-[#09090B]'
                  : request.status === 'needs_revision'
                  ? 'bg-amber-50 dark:bg-amber-950/35 border-amber-200 dark:border-amber-800/50 text-amber-700 dark:text-amber-300'
                  : request.status === 'rejected'
                  ? 'bg-rose-50 dark:bg-rose-950/30 border-rose-200 dark:border-rose-900/50 text-rose-700 dark:text-rose-300'
                  : 'bg-[#F4F4F5] dark:bg-[#1C1C20] border-[#E4E4E7] dark:border-[#27272A] text-[#09090B] dark:text-zinc-200'
              }`}
            >
              {request.status === 'approved'
                ? t('approvedStatus')
                : request.status === 'needs_revision'
                ? t('needsRevisionStatus')
                : request.status === 'rejected'
                ? t('rejectedStatus')
                : t('pendingStatus')}
            </span>
          </div>

          {/* Grouped Apple Health Inset Macro Card */}
          <div className="bg-[#F2F2F7] dark:bg-[#2C2C2E]/80 p-5 rounded-2xl border border-[#E5E5EA] dark:border-[#38383A] space-y-3.5">
            <div className="flex items-baseline justify-between">
              <span className="text-[11px] font-semibold tracking-wider uppercase text-[#8E8E93]">
                {t('nutritionalValues')}
              </span>
              <span className="text-2xl font-bold text-[#1C1C1E] dark:text-white tabular-nums">
                {request.calories} <span className="text-xs font-semibold text-[#8E8E93]">kcal</span>
              </span>
            </div>

            <div className="flex h-2.5 rounded-full overflow-hidden gap-0.5 p-0.5 bg-white dark:bg-[#1C1C1E] border border-black/[0.04] dark:border-white/5">
              {macroRatio.pPct > 0 && (
                <div style={{ width: `${macroRatio.pPct}%` }} className="h-full rounded-full bg-[#1C1C1E] dark:bg-white transition-all duration-300" />
              )}
              {macroRatio.cPct > 0 && (
                <div style={{ width: `${macroRatio.cPct}%` }} className="h-full rounded-full bg-[#71717A] dark:bg-[#98989D] transition-all duration-300" />
              )}
              {macroRatio.fPct > 0 && (
                <div style={{ width: `${macroRatio.fPct}%` }} className="h-full rounded-full bg-[#D4D4D8] dark:bg-[#52525B] transition-all duration-300" />
              )}
            </div>

            <div className="grid grid-cols-3 gap-2.5">
              <div className="bg-white dark:bg-[#1C1C1E] rounded-xl px-3 py-2.5 border border-black/[0.04] dark:border-white/5 shadow-2xs space-y-2">
                <div className="flex items-center justify-between text-[11px] font-medium text-[#6E6E73] dark:text-[#98989D]">
                  <span>{t('proteinLabel')}</span>
                  <span className="text-[10px] font-semibold tabular-nums text-[#8E8E93]">{macroRatio.pPct}%</span>
                </div>
                <span className="text-base font-bold text-[#1C1C1E] dark:text-white tabular-nums block leading-none">
                  {request.protein_g} g
                </span>
                <div className="h-1.5 rounded-full bg-[#F2F2F7] dark:bg-[#2C2C2E] overflow-hidden">
                  <div
                    style={{ width: `${Math.max(request.protein_g > 0 ? 8 : 0, macroRatio.pPct)}%` }}
                    className="h-full rounded-full bg-[#1C1C1E] dark:bg-white transition-all duration-300"
                  />
                </div>
              </div>
              <div className="bg-white dark:bg-[#1C1C1E] rounded-xl px-3 py-2.5 border border-black/[0.04] dark:border-white/5 shadow-2xs space-y-2">
                <div className="flex items-center justify-between text-[11px] font-medium text-[#6E6E73] dark:text-[#98989D]">
                  <span>{t('carbsLabel')}</span>
                  <span className="text-[10px] font-semibold tabular-nums text-[#8E8E93]">{macroRatio.cPct}%</span>
                </div>
                <span className="text-base font-bold text-[#1C1C1E] dark:text-white tabular-nums block leading-none">
                  {request.carbs_g} g
                </span>
                <div className="h-1.5 rounded-full bg-[#F2F2F7] dark:bg-[#2C2C2E] overflow-hidden">
                  <div
                    style={{ width: `${Math.max(request.carbs_g > 0 ? 8 : 0, macroRatio.cPct)}%` }}
                    className="h-full rounded-full bg-[#71717A] dark:bg-[#98989D] transition-all duration-300"
                  />
                </div>
              </div>
              <div className="bg-white dark:bg-[#1C1C1E] rounded-xl px-3 py-2.5 border border-black/[0.04] dark:border-white/5 shadow-2xs space-y-2">
                <div className="flex items-center justify-between text-[11px] font-medium text-[#6E6E73] dark:text-[#98989D]">
                  <span>{t('fatLabel')}</span>
                  <span className="text-[10px] font-semibold tabular-nums text-[#8E8E93]">{macroRatio.fPct}%</span>
                </div>
                <span className="text-base font-bold text-[#1C1C1E] dark:text-white tabular-nums block leading-none">
                  {request.fat_g} g
                </span>
                <div className="h-1.5 rounded-full bg-[#F2F2F7] dark:bg-[#2C2C2E] overflow-hidden">
                  <div
                    style={{ width: `${Math.max(request.fat_g > 0 ? 8 : 0, macroRatio.fPct)}%` }}
                    className="h-full rounded-full bg-[#A1A1AA] dark:bg-[#636366] transition-all duration-300"
                  />
                </div>
              </div>
            </div>
          </div>

          {/* Grouped Metadata Rows */}
          <div className="rounded-xl border border-[#E4E4E7] dark:border-[#27272A] divide-y divide-[#E4E4E7] dark:divide-[#27272A] text-xs">
            <div className="px-4 py-3 flex items-center justify-between">
              <span className="text-[#71717A] dark:text-zinc-400">{t('submittedByLabel')}</span>
              <div className="flex items-center space-x-2">
                <div className="relative w-5 h-5 rounded-full flex items-center justify-center font-bold text-[10px] shrink-0 bg-[#F4F4F5] dark:bg-[#27272A] text-[#09090B] dark:text-white overflow-hidden">
                  {submitterAvatar ? (
                    <img
                      src={submitterAvatar}
                      alt={submitterName}
                      className="w-full h-full object-cover rounded-full absolute inset-0"
                      onError={(e) => {
                        (e.currentTarget as HTMLElement).style.display = 'none';
                      }}
                    />
                  ) : null}
                  <span>{submitterName?.[0]?.toUpperCase() || 'U'}</span>
                </div>
                <strong className="text-[#09090B] dark:text-zinc-100 font-semibold">
                  {submitterName}
                </strong>
              </div>
            </div>
            <div className="px-4 py-3 flex items-center justify-between">
              <span className="text-[#71717A] dark:text-zinc-400 flex items-center space-x-1.5">
                <Clock className="w-3.5 h-3.5" />
                <span>{t('requestDateLabel')}</span>
              </span>
              <strong className="text-[#09090B] dark:text-zinc-100 font-semibold">
                {formatDate(request.created_at)}
              </strong>
            </div>
            {request.notes && (
              <div className="px-4 py-3 space-y-1 bg-[#FAFAFA] dark:bg-[#1C1C20]/60">
                <span className="text-[#71717A] dark:text-zinc-400 block">{t('submissionNotes')}</span>
                <p className="text-sm text-[#09090B] dark:text-zinc-200 leading-relaxed">
                  {request.notes}
                </p>
              </div>
            )}
          </div>

          {/* Confirmation / Notes Section */}
          {pendingAction === 'approve' && (
            <div className="space-y-1.5 p-4 rounded-xl bg-emerald-50 dark:bg-[#14331C] border border-emerald-200 dark:border-[#24472D] animate-row-in">
              <p className="text-xs font-bold text-[#15803D] dark:text-[#4ADE80]">
                {t('confirmApproveTitle')}
              </p>
              <p className="text-xs text-[#2E5436] dark:text-emerald-200/90 leading-relaxed">
                {t('confirmApproveDesc')}
              </p>
            </div>
          )}

          {(pendingAction === 'needs_revision' || pendingAction === 'reject') && (
            <div className="space-y-2 p-4 rounded-xl bg-[#F4F4F5] dark:bg-[#1C1C20] border border-[#E4E4E7] dark:border-[#27272A] animate-row-in">
              <label
                className={`text-xs font-semibold flex items-center space-x-1.5 ${
                  pendingAction === 'needs_revision'
                    ? 'text-amber-600 dark:text-amber-400'
                    : 'text-rose-600 dark:text-rose-400'
                }`}
              >
                <AlertCircle className="w-4 h-4 stroke-[2]" />
                <span>
                  {pendingAction === 'needs_revision'
                    ? t('revisionNotesPrompt')
                    : t('rejectReasonPrompt')}
                </span>
              </label>
              <textarea
                value={rejectReason}
                onChange={(e) => {
                  setRejectReason(e.target.value);
                  if (validationError) setValidationError('');
                }}
                rows={2}
                className="w-full text-xs p-3 rounded-lg border border-[#D4D4D8] dark:border-[#27272A] bg-white dark:bg-[#141417] text-[#09090B] dark:text-zinc-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-zinc-900 dark:focus-visible:ring-zinc-100"
                placeholder={
                  language === 'id'
                    ? 'Tulis catatan perbaikan atau alasan agar pengguna tahu apa yang harus diubah...'
                    : 'Explain what needs revision or why this does not meet standards...'
                }
              />
              {validationError && (
                <p className="text-xs text-rose-600 dark:text-rose-400">{validationError}</p>
              )}
            </div>
          )}
        </div>

        {/* Footer Actions */}
        <div className="flex items-center justify-end flex-wrap gap-2 px-6 py-4 bg-[#FAFAFA] dark:bg-[#141417] border-t border-[#E4E4E7] dark:border-[#27272A]">
          <button
            type="button"
            disabled={isSubmitting}
            onClick={() => (pendingAction ? setPendingAction(null) : onClose())}
            className="px-4 py-2 rounded-lg text-xs sm:text-sm font-semibold text-[#52525B] dark:text-zinc-300 hover:bg-[#F4F4F5] dark:hover:bg-[#1C1C20] transition-colors cursor-pointer"
          >
            {pendingAction ? (language === 'id' ? 'Kembali' : 'Back') : t('cancel')}
          </button>

          {canModerate && (
            <>
              {!pendingAction ? (
                <>
                  <button
                    type="button"
                    onClick={() => setPendingAction('reject')}
                    disabled={isSubmitting}
                    className="px-4 py-2 rounded-lg text-xs sm:text-sm font-semibold text-rose-600 dark:text-rose-400 bg-white dark:bg-[#1C1C20] hover:bg-rose-50 dark:hover:bg-rose-950/30 border border-[#E4E4E7] dark:border-[#27272A] transition-colors cursor-pointer"
                  >
                    {t('rejectSubmission')}
                  </button>
                  {request.status === 'pending' && (
                    <button
                      type="button"
                      onClick={() => setPendingAction('needs_revision')}
                      disabled={isSubmitting}
                      className="px-4 py-2 rounded-lg text-xs sm:text-sm font-semibold text-amber-700 dark:text-amber-300 bg-amber-50 dark:bg-amber-950/35 hover:bg-amber-100 border border-amber-200 dark:border-amber-800/50 flex items-center space-x-1.5 transition-colors cursor-pointer"
                    >
                      <RotateCcw className="w-3.5 h-3.5" />
                      <span>{t('needsRevisionAction')}</span>
                    </button>
                  )}
                  <button
                    type="button"
                    onClick={() => setPendingAction('approve')}
                    disabled={isSubmitting}
                    className="px-5 py-2 rounded-lg text-xs sm:text-sm font-semibold bg-[#18181B] text-white dark:bg-[#FAFAFA] dark:text-[#09090B] hover:bg-[#27272A] dark:hover:bg-[#E4E4E7] transition-colors flex items-center space-x-1.5 cursor-pointer"
                  >
                    <Check className="w-4 h-4 stroke-[2.2]" />
                    <span>{t('approveAndPublish')}</span>
                  </button>
                </>
              ) : (
                <button
                  type="button"
                  onClick={handleConfirmAction}
                  disabled={isSubmitting}
                  className={`px-5 py-2 rounded-lg text-xs sm:text-sm font-semibold text-white transition-colors cursor-pointer ${
                    pendingAction === 'approve'
                      ? 'bg-[#16A34A] hover:bg-emerald-700'
                      : pendingAction === 'needs_revision'
                      ? 'bg-amber-500 hover:bg-amber-600'
                      : 'bg-rose-600 hover:bg-rose-500'
                  }`}
                >
                  {pendingAction === 'approve'
                    ? t('confirmApproveBtn')
                    : pendingAction === 'needs_revision'
                    ? t('confirmRevisionBtn')
                    : t('confirmRejectBtn')}
                </button>
              )}
            </>
          )}
        </div>
      </div>
    </div>,
    document.body
  );
};
